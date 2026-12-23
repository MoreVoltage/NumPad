//
//  AppDelegate.swift
//  NumPad
//
//  Created by Lasha Efremidze on 2/19/17.
//  Copyright © 2017 MoreVoltage. All rights reserved.
//

import UIKit
import SwiftRater
import FirebasePerformance
import UserNotifications
#if canImport(FirebaseMessaging)
import FirebaseMessaging
#endif

@main
class AppDelegate: UIResponder, UIApplicationDelegate {

    // Window creation lives in SceneDelegate under the UIScene lifecycle.
    let pendingDeepLinkRequest = PendingDeepLinkRequest()
    var pendingURL: URL? {
        get { pendingDeepLinkRequest.url }
        set { pendingDeepLinkRequest.url = newValue }
    }
    /// Queued when the user taps a What’s New local notification before the lifecycle host is ready.
    var pendingWhatsNewAction: WhatsNewCampaign.PendingNotificationAction?
    private let managedProfileCoordinator = ManagedProfileCoordinator()
    private var entitlementObserver: NSObjectProtocol?
    
    override init() {
        super.init()
        
        UIViewController.classInit
    }
    
    func application(_ application: UIApplication, didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?) -> Bool {
        // Override point for customization after application launch.
        #if DEBUG
        // XCUITest app-group state can outlive a simulator reinstall. Reset before any startup
        // migration, entitlement, management, or Cloud Sync work can observe stale values.
        OnboardingFlow.applyUITestStateIfRequested()
        DeepLinkRouter.applyUITestAppGroupResetIfRequested()
        #endif
        Analytics.start
        // Configure Remote Config here (process launch), not only from ViewController.finishLaunch()
        // (scene/window launch): App Intents (Siri/Shortcuts/Spotlight — see NumPadShortcuts) run
        // with openAppWhenRun == false, so the process launches and this fires, but no UIScene/window
        // is ever created and ViewController.viewDidLoad() never runs. Without this, RC.configureDefaults()
        // never runs for a headless intent launch, so RemoteConfig.boolValue reads (e.g.
        // RemoteConfigManager.shared.appIntentsEnabled) return the unconfigured default of false and
        // every intent perform() throws NumPadIntentError.disabled. See CLAUDE.md/moonshot review notes.
        RemoteConfigManager.start()
        KeyboardProfileMigration.runIfNeeded()
        managedProfileCoordinator.applyCurrentConfiguration()
        entitlementObserver = NotificationCenter.default.addObserver(
            forName: StoreManager.entitlementsDidChange,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            self?.managedProfileCoordinator.applyCurrentConfiguration()
        }
        CloudSyncProfiles.install()
        Theme.configure()
        SwiftRater.configure()
        SettingsBundle.update()
        UNUserNotificationCenter.current().delegate = self
        #if canImport(FirebaseMessaging)
        Messaging.messaging().delegate = self
        #endif
        // Re-register when the user already granted notification permission on a prior launch.
        PushRegistration.registerForRemoteNotificationsIfAuthorized()
        return true
    }

    func application(_ application: UIApplication, didRegisterForRemoteNotificationsWithDeviceToken deviceToken: Data) {
        PushRegistration.setAPNsDeviceToken(deviceToken)
    }

    func application(_ application: UIApplication, didFailToRegisterForRemoteNotificationsWithError error: Error) {
        #if DEBUG
        print("APNs registration failed: \(error.localizedDescription)")
        #endif
    }

    /// Silent (`content-available: 1`) push handler. Backs the `remote-notification` background
    /// mode declared in Info.plist: iOS wakes the process for ~30s and expects the completion
    /// handler to be called with an accurate result — reporting `.newData` when nothing was
    /// fetched gets the app throttled, so each branch reports honestly.
    ///
    /// The only server-driven state we currently refresh this way is Remote Config (kill
    /// switches, pack availability, price copy), which the keyboard extension reads out of the
    /// shared app group — so a bad rollout can be pulled without waiting for the user to next
    /// open the container app.
    func application(
        _ application: UIApplication,
        didReceiveRemoteNotification userInfo: [AnyHashable: Any],
        fetchCompletionHandler completionHandler: @escaping (UIBackgroundFetchResult) -> Void
    ) {
        #if canImport(FirebaseMessaging)
        Messaging.messaging().appDidReceiveMessage(userInfo)
        #endif

        // An alert-carrying push has nothing to fetch: iOS delivers it to the user directly.
        guard let aps = userInfo["aps"] as? [String: Any],
              aps["content-available"] as? Int == 1 else {
            completionHandler(.noData)
            return
        }

        // expirationDuration 0: bypass Firebase's 12h default minimumFetchInterval, which would
        // otherwise serve this background wake straight from cache and never reach the network.
        RemoteConfigManager.shared.fetchAndActivate(expirationDuration: 0) { changed in
            completionHandler(changed ? .newData : .noData)
        }
    }
    
    func applicationWillResignActive(_ application: UIApplication) {
        Analytics.logEvent(name: "session", attributes: ["reversed_mode": Keyboard.isReversedMode, "rounded_corners": Keyboard.hasRoundedCorners, "grid": Keyboard.hasGrid, "keyboard_type": KeyboardType.selected.rawValue, "keyboard_theme": KeyboardTheme.selected.rawValue, "automatic_dark_mode": KeyboardTheme.automaticDarkMode])
        SessionMilestone.recordSession()
    }

    /// Foreground work shared by both lifecycles. UIKit does **not** call
    /// `applicationWillEnterForeground(_:)` on the app delegate once a scene delegate exists, and
    /// this app adopts UIScene (see UIApplicationSceneManifest in Info.plist) — so
    /// `SceneDelegate.sceneWillEnterForeground(_:)` is the path that actually runs. Both entry
    /// points call this; every step is idempotent, so a double invocation is harmless.
    func handleWillEnterForeground() {
        managedProfileCoordinator.applyCurrentConfiguration()
        // Converge a token delivery that failed while offline / against a 5xx.
        PushTokenSync.retryPendingIfNeeded()
    }

    func applicationWillEnterForeground(_ application: UIApplication) {
        handleWillEnterForeground()
    }

    // MARK: - UIScene support

    func application(_ application: UIApplication, configurationForConnecting connectingSceneSession: UISceneSession, options: UIScene.ConnectionOptions) -> UISceneConfiguration {
        let config = UISceneConfiguration(name: "Default Configuration", sessionRole: connectingSceneSession.role)
        config.delegateClass = SceneDelegate.self
        return config
    }

    // Legacy deep-link handler (pre-scene lifecycle fallback)
    func application(_ app: UIApplication, open url: URL, options: [UIApplication.OpenURLOptionsKey : Any] = [:]) -> Bool {
        if DeepLinkRouter.parse(url) != nil {
            self.pendingURL = url
            return true
        }
        return false
    }

}

extension AppDelegate {
    struct SettingsBundle {
        static func update() {
            UserDefaults.standard.set(Bundle.main.version, forKey: "Version")
            UserDefaults.standard.set(Bundle.main.build, forKey: "Build")
        }
    }
    struct Theme {
        static func configure() {
            let navAppearance = UINavigationBarAppearance()
            navAppearance.configureWithOpaqueBackground()
            navAppearance.backgroundColor = .primary
            navAppearance.shadowColor = nil
            navAppearance.titleTextAttributes = [.foregroundColor: UIColor.white, .font: UIFont.preferredFont(for: .body, weight: .bold)]
            UINavigationBar.appearance().standardAppearance = navAppearance
            UINavigationBar.appearance().scrollEdgeAppearance = navAppearance
            UINavigationBar.appearance().compactAppearance = navAppearance
            UINavigationBar.appearance().tintColor = .white
            UISwitch.appearance().onTintColor = .primary
        }
    }
}

extension AppDelegate: UNUserNotificationCenterDelegate {
    /// Show What’s New banners while the app is foregrounded (default is to suppress).
    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification,
        withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void
    ) {
        if WhatsNewCampaign.pendingAction(forNotificationIdentifier: notification.request.identifier) != nil {
            completionHandler([.banner, .sound])
        } else {
            completionHandler([])
        }
    }

    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        didReceive response: UNNotificationResponse,
        withCompletionHandler completionHandler: @escaping () -> Void
    ) {
        let id = response.notification.request.identifier
        if let action = WhatsNewCampaign.pendingAction(forNotificationIdentifier: id) {
            pendingWhatsNewAction = action
            // Try to present immediately if the lifecycle host is already visible.
            if let root = UIApplication.shared.connectedScenes
                .compactMap({ $0 as? UIWindowScene })
                .flatMap({ $0.windows })
                .first(where: { $0.isKeyWindow })?
                .rootViewController
            {
                let host = deepestLifecycleHost(from: root)
                if let viewController = host as? ViewController, viewController.view.window != nil {
                    let action = pendingWhatsNewAction
                    pendingWhatsNewAction = nil
                    WhatsNewCampaign.handlePendingNotificationAction(action, from: viewController)
                }
            }
        }
        completionHandler()
    }

    private func deepestLifecycleHost(from root: UIViewController) -> UIViewController {
        if let nav = root as? UINavigationController, let top = nav.viewControllers.first {
            return top
        }
        return root
    }
}

#if canImport(FirebaseMessaging)
extension AppDelegate: MessagingDelegate {
    func messaging(_ messaging: Messaging, didReceiveRegistrationToken fcmToken: String?) {
        guard let fcmToken else { return }
        PushRegistration.storeFCMToken(fcmToken)
    }
}
#endif
