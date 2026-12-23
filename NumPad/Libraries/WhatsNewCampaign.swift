//
//  WhatsNewCampaign.swift
//  NumPad
//
//  Versioned “What’s New” campaign for the container app: one-shot Features & Guide wizard on
//  first open of a campaign ID, a local review notification at +24h, and an in-app review alert
//  on the next open after that delay. Remote push registration (APNs/FCM) is handled separately
//  by `PushRegistration` after notification auth is granted. App target only.
//

import UIKit
import UserNotifications
import SwiftRater

enum WhatsNewCampaign {
    /// Bump to re-run the wizard + notification schedule for a future release.
    /// Keep in sync with `WhatsNewPromo.currentCampaignID` (shared with the keyboard).
    static var currentCampaignID: String { WhatsNewPromo.currentCampaignID }
    static let reviewDelay: TimeInterval = 24 * 3600
    /// Short-delay “check out features” teaser when auth is already granted but the wizard has
    /// not presented yet (user opens briefly then leaves). Cancelled once the wizard shows.
    static let featuresNotifyAfter: TimeInterval = 1 * 3600

    static let featuresNotificationID = "numpad.whatsnew.features"
    static let reviewNotificationID = "numpad.whatsnew.review"

    enum PendingNotificationAction: Equatable {
        case features
        case review
    }

    // MARK: - Persistence

    @UserDefault(key: Constants.whatsNewOpenedAt.rawValue, defaultValue: 0.0, userDefaults: .group)
    private static var openedAtTimestamp: Double

    @UserDefault(key: Constants.whatsNewReviewPrompted.rawValue, defaultValue: false, userDefaults: .group)
    private static var reviewPrompted: Bool

    @UserDefault(key: Constants.whatsNewPrepromptShown.rawValue, defaultValue: false, userDefaults: .group)
    static var prepromptShown: Bool

    /// Campaign ID for which one-shot flags were last reset. Distinct from
    /// `WhatsNewPromo.completedCampaignID` (wizard completion) so soft-ask / review state can
    /// re-arm when the campaign ID bumps without resetting again on every launch while the
    /// wizard is still pending.
    @UserDefault(key: Constants.whatsNewPreparedCampaignID.rawValue, defaultValue: "", userDefaults: .group)
    private static var preparedCampaignID: String

    // MARK: - Pure logic (unit-tested)

    /// Show the Features & Guide wizard when the install has not yet completed `current` campaign.
    static func shouldShowWizard(lastCampaignID: String, current: String = WhatsNewPromo.currentCampaignID) -> Bool {
        lastCampaignID != current
    }

    /// In-app (or notification-driven) review prompt once `delay` has elapsed since first campaign open.
    static func shouldPromptReview(openedAt: Date?, now: Date, alreadyPrompted: Bool,
                                   delay: TimeInterval = reviewDelay) -> Bool {
        guard let openedAt, !alreadyPrompted else { return false }
        return now.timeIntervalSince(openedAt) >= delay
    }

    /// Soft-ask once per campaign while OS notification auth is still undetermined.
    static func shouldOfferPreprompt(prepromptShown: Bool, authDetermined: Bool) -> Bool {
        !prepromptShown && !authDetermined
    }

    /// Whether entering `current` should clear prior-campaign one-shots.
    static func shouldPrepareCampaign(preparedCampaignID: String,
                                      current: String = WhatsNewPromo.currentCampaignID) -> Bool {
        preparedCampaignID != current
    }

    // MARK: - Runtime

    /// One-time arm for `currentCampaignID`: clears prior-campaign preprompt / review / open stamp.
    static func prepareNewCampaignIfNeeded() {
        guard shouldPrepareCampaign(preparedCampaignID: preparedCampaignID) else { return }
        preparedCampaignID = currentCampaignID
        prepromptShown = false
        reviewPrompted = false
        openedAtTimestamp = 0
    }

    static var needsWizard: Bool {
        shouldShowWizard(lastCampaignID: WhatsNewPromo.completedCampaignID)
    }

    static var openedAt: Date? {
        openedAtTimestamp > 0 ? Date(timeIntervalSince1970: openedAtTimestamp) : nil
    }

    /// Consume the wizard one-shot: stamp campaign ID + open time. Call only when about to present.
    static func markWizardShown(now: Date = Date()) {
        WhatsNewPromo.completedCampaignID = currentCampaignID
        if openedAtTimestamp <= 0 {
            openedAtTimestamp = now.timeIntervalSince1970
        }
        cancelFeaturesNotification()
        // Hide the in-keyboard promo chip without requiring the user to dismiss it manually.
        SettingsSync.post()
    }

    /// Deep link / notification path into Features Guide: stamp the campaign open if needed.
    static func noteOpenedFromDeepLink() {
        prepareNewCampaignIfNeeded()
        if needsWizard {
            markWizardShown()
            scheduleReviewNotificationIfAuthorized()
        }
    }

    static func markReviewPrompted() {
        reviewPrompted = true
        cancelReviewNotification()
    }

    // MARK: - Scheduling

    /// Schedule the +24h review local notification from `openedAt` (or `now` if unset).
    static func scheduleReviewNotification(now: Date = Date()) {
        let start = openedAt ?? now
        let fireDate = start.addingTimeInterval(reviewDelay)
        let interval = fireDate.timeIntervalSince(now)
        guard interval >= 1 else { return }
        addNotification(
            id: reviewNotificationID,
            after: interval,
            title: NSLocalizedString("Enjoying NumPad?", comment: "What’s New review notification title"),
            body: NSLocalizedString(
                "Tap to leave a quick App Store review — it helps a lot.",
                comment: "What’s New review notification body")
        )
    }

    /// Schedule the short-delay features teaser only while the wizard is still pending.
    static func scheduleFeaturesNotificationIfNeeded() {
        guard needsWizard else { return }
        addNotification(
            id: featuresNotificationID,
            after: featuresNotifyAfter,
            title: NSLocalizedString("What’s new in NumPad", comment: "What’s New features notification title"),
            body: NSLocalizedString(
                "Check out the latest features — open NumPad for a quick tour.",
                comment: "What’s New features notification body")
        )
    }

    static func cancelFeaturesNotification() {
        UNUserNotificationCenter.current()
            .removePendingNotificationRequests(withIdentifiers: [featuresNotificationID])
    }

    static func cancelReviewNotification() {
        UNUserNotificationCenter.current()
            .removePendingNotificationRequests(withIdentifiers: [reviewNotificationID])
    }

    /// After notification auth is granted: schedule review (if wizard already stamped) and/or the
    /// features teaser (if wizard still pending).
    static func scheduleAfterAuthorizationGranted() {
        if needsWizard {
            scheduleFeaturesNotificationIfNeeded()
        }
        if openedAt != nil, !reviewPrompted {
            scheduleReviewNotification()
        }
        PushRegistration.registerForRemoteNotificationsIfAuthorized()
    }

    /// If auth is already authorized when a new campaign starts, arm the features teaser so a
    /// brief open still yields a “check out features” alert without requiring a second soft-ask.
    static func armFeaturesTeaserIfAuthorized() {
        guard needsWizard else { return }
        UNUserNotificationCenter.current().getNotificationSettings { settings in
            guard settings.authorizationStatus == .authorized
                    || settings.authorizationStatus == .provisional else { return }
            scheduleFeaturesNotificationIfNeeded()
        }
    }

    private static func addNotification(id: String, after: TimeInterval, title: String, body: String) {
        let content = UNMutableNotificationContent()
        content.title = title
        content.body = body
        content.sound = .default
        content.userInfo = ["whats_new": id]
        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: after, repeats: false)
        UNUserNotificationCenter.current().add(UNNotificationRequest(identifier: id, content: content, trigger: trigger))
    }

    // MARK: - Presentation

    /// Push Features & Guide once per campaign. Uses a short delay so onboarding / first-run
    /// upsells can claim the screen first; does not consume the one-shot if a modal is present.
    static func presentWizardIfNeeded(from presenter: UIViewController) {
        prepareNewCampaignIfNeeded()
        guard needsWizard else { return }
        armFeaturesTeaserIfAuthorized()
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) { [weak presenter] in
            guard let presenter,
                  presenter.presentedViewController == nil,
                  needsWizard
            else { return }
            markWizardShown()
            scheduleReviewNotificationIfAuthorized()
            _ = DeepLinkRouter.presentFeaturesGuide(from: presenter)
            Analytics.logEvent(name: "whats_new_wizard_shown", attributes: ["campaign": currentCampaignID])
            // Soft-ask after the open stamp so same-session users (who never background) still
            // get a chance to enable notifications for the +24h review reminder.
            WhatsNewPreprompt.presentIfNeeded(from: presenter)
        }
    }

    /// In-app review alert after the 24h gate. One-shot; Rate opens the App Store review flow.
    static func presentReviewIfNeeded(from presenter: UIViewController) {
        guard shouldPromptReview(openedAt: openedAt, now: Date(), alreadyPrompted: reviewPrompted)
        else { return }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) { [weak presenter] in
            guard let presenter,
                  presenter.presentedViewController == nil,
                  shouldPromptReview(openedAt: openedAt, now: Date(), alreadyPrompted: reviewPrompted)
            else { return }
            presentReviewAlert(from: presenter)
        }
    }

    /// Force the review alert (notification tap). Still one-shot via `markReviewPrompted`.
    static func presentReviewAlert(from presenter: UIViewController) {
        guard !reviewPrompted else { return }
        markReviewPrompted()
        let alert = UIAlertController(
            title: NSLocalizedString("Enjoying NumPad?", comment: "What’s New review alert title"),
            message: NSLocalizedString(
                "If NumPad is useful, a quick App Store review helps other people find it.",
                comment: "What’s New review alert message"),
            preferredStyle: .alert)
        alert.addAction(UIAlertAction(
            title: NSLocalizedString("Not now", comment: "What’s New review decline"),
            style: .cancel,
            handler: { _ in
                Analytics.logEvent(name: "whats_new_review_declined", attributes: ["campaign": currentCampaignID])
            }))
        alert.addAction(UIAlertAction(
            title: NSLocalizedString("Rate NumPad", comment: "What’s New review accept"),
            style: .default,
            handler: { _ in
                SwiftRater.rateApp(host: presenter)
                Analytics.logEvent(name: "whats_new_review_accepted", attributes: ["campaign": currentCampaignID])
            }))
        presenter.present(alert, animated: true)
    }

    /// Drain a notification-tap action queued by `AppDelegate`.
    static func handlePendingNotificationAction(_ action: PendingNotificationAction?,
                                                from presenter: UIViewController) {
        guard let action else { return }
        switch action {
        case .features:
            if needsWizard {
                markWizardShown()
                scheduleReviewNotificationIfAuthorized()
            }
            _ = DeepLinkRouter.presentFeaturesGuide(from: presenter)
        case .review:
            presentReviewAlert(from: presenter)
        }
    }

    static func pendingAction(forNotificationIdentifier id: String) -> PendingNotificationAction? {
        switch id {
        case featuresNotificationID: return .features
        case reviewNotificationID: return .review
        default: return nil
        }
    }

    private static func scheduleReviewNotificationIfAuthorized() {
        UNUserNotificationCenter.current().getNotificationSettings { settings in
            let ok = settings.authorizationStatus == .authorized
                || settings.authorizationStatus == .provisional
            guard ok, !reviewPrompted else { return }
            scheduleReviewNotification()
        }
    }
}
