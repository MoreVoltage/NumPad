//
//  PushRegistration.swift
//  NumPad
//
//  APNs + Firebase Cloud Messaging registration for the container app. Call after notification
//  authorization is granted (What’s New / Early Bird soft-asks, or a later launch when already
//  authorized). App target only — the keyboard extension never registers for remote push.
//

import UIKit
import UserNotifications
#if canImport(FirebaseMessaging)
import FirebaseMessaging
#endif

enum PushRegistration {
    /// The single source of truth for what we ask the OS for. Every soft-ask (Early Bird,
    /// What’s New) routes through this so the granted option set can never drift between call
    /// sites — a payload carrying `badge` silently no-ops if `.badge` was never requested.
    static let authorizationOptions: UNAuthorizationOptions = [.alert, .sound, .badge]

    /// Ask the system for a remote-notification device token when (and only when) the user has
    /// already authorized alerts / provisional delivery.
    static func registerForRemoteNotificationsIfAuthorized() {
        UNUserNotificationCenter.current().getNotificationSettings { settings in
            let ok = settings.authorizationStatus == .authorized
                || settings.authorizationStatus == .provisional
            guard ok else { return }
            DispatchQueue.main.async {
                UIApplication.shared.registerForRemoteNotifications()
            }
        }
    }

    /// Forward the APNs device token to Firebase Messaging when the pod is linked.
    static func setAPNsDeviceToken(_ deviceToken: Data) {
        #if canImport(FirebaseMessaging)
        Messaging.messaging().apnsToken = deviceToken
        #endif
    }

    #if canImport(FirebaseMessaging)
    /// Persist the FCM registration token and hand it to `PushTokenSync` for server delivery.
    /// Firebase re-issues this token on reinstall, restore-from-backup and periodic rotation, so
    /// this runs more than once per install and must stay idempotent.
    static func storeFCMToken(_ token: String) {
        UserDefaults.group.set(token, forKey: Constants.fcmRegistrationToken.rawValue)
        PushTokenSync.submit(token: token)
    }
    #endif

    /// The last FCM registration token we saw, if any.
    static var currentFCMToken: String? {
        UserDefaults.group.string(forKey: Constants.fcmRegistrationToken.rawValue)
    }
}
