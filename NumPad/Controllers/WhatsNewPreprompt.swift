//
//  WhatsNewPreprompt.swift
//  NumPad
//
//  In-app soft-ask before the system notification permission dialog for the What’s New campaign.
//  Shown at most once per campaign to any user whose notification auth is still undetermined —
//  not EarlyBird-gated (unlike UpdatesPreprompt). App target only.
//

import UIKit
import UserNotifications

enum WhatsNewPreprompt {
    /// Present the soft-ask when this campaign still needs notification delivery and the OS has
    /// not yet recorded a notification authorization decision.
    static func presentIfNeeded(from presenter: UIViewController) {
        WhatsNewCampaign.prepareNewCampaignIfNeeded()

        // Wait until the Features Guide wizard has stamped this campaign open so the soft-ask
        // doesn't compete with the wizard push on the same cold launch.
        guard WhatsNewCampaign.openedAt != nil else { return }
        guard WhatsNewCampaign.prepromptShown == false else { return }

        UNUserNotificationCenter.current().getNotificationSettings { settings in
            let authDetermined = settings.authorizationStatus != .notDetermined
            let shouldOffer = WhatsNewCampaign.shouldOfferPreprompt(
                prepromptShown: WhatsNewCampaign.prepromptShown,
                authDetermined: authDetermined)

            if !shouldOffer {
                // Already authorized (or previously declined in Settings) — arm schedules when we can.
                if settings.authorizationStatus == .authorized
                    || settings.authorizationStatus == .provisional {
                    WhatsNewCampaign.scheduleAfterAuthorizationGranted()
                }
                return
            }

            DispatchQueue.main.async {
                // Another modal may have appeared while we queried settings — retry later without
                // consuming the one-shot flag.
                guard presenter.presentedViewController == nil else { return }
                presentAlert(from: presenter)
            }
        }
    }

    private static func presentAlert(from presenter: UIViewController) {
        let alert = UIAlertController(
            title: NSLocalizedString("Stay in the loop", comment: "What’s New notification pre-prompt title"),
            message: NSLocalizedString(
                "NumPad can remind you about new features and ask for a review later — occasional, never spam.",
                comment: "What’s New notification pre-prompt message"),
            preferredStyle: .alert)

        alert.addAction(UIAlertAction(
            title: NSLocalizedString("Not now", comment: "What’s New pre-prompt decline"),
            style: .cancel,
            handler: { _ in
                WhatsNewCampaign.prepromptShown = true
            }))

        alert.addAction(UIAlertAction(
            title: NSLocalizedString("Turn on updates", comment: "What’s New pre-prompt opt-in"),
            style: .default,
            handler: { _ in
                WhatsNewCampaign.prepromptShown = true
                requestAuthorizationThenSchedule()
            }))

        presenter.present(alert, animated: true)
    }

    private static func requestAuthorizationThenSchedule() {
        UNUserNotificationCenter.current().requestAuthorization(options: PushRegistration.authorizationOptions) { granted, _ in
            guard granted else { return }
            WhatsNewCampaign.scheduleAfterAuthorizationGranted()
        }
    }
}
