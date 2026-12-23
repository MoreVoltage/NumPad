//
//  PushTokenSync.swift
//  NumPad
//
//  Ships the FCM registration token to a backend so pushes can be targeted per device rather
//  than broadcast to a topic. App target only — the keyboard extension never registers for push.
//
//  The endpoint is *not* compiled in: it comes from the Firebase Remote Config key
//  `push_token_sync_endpoint`, empty by default. With no endpoint configured this file is inert
//  (no network, no retries), so it ships safely ahead of the backend, and the backend can be
//  pointed elsewhere or killed without an App Store release.
//

import Foundation
import UIKit

enum PushTokenSync {

    // MARK: - Entry points

    /// Called on every FCM token issuance (`MessagingDelegate.didReceiveRegistrationToken`).
    /// Idempotent: a token already delivered to the current endpoint is skipped, so the periodic
    /// re-issues Firebase performs don't generate redundant traffic.
    static func submit(token: String) {
        guard let endpoint = endpoint else { return }
        guard fingerprint(token: token, endpoint: endpoint) != lastSyncedFingerprint else { return }
        post(token: token, endpoint: endpoint)
    }

    /// Retry a previously failed delivery. Wired to `applicationWillEnterForeground` so a device
    /// that was offline (or hit a 5xx) converges without waiting for the next token rotation.
    static func retryPendingIfNeeded() {
        guard isPending,
              let token = PushRegistration.currentFCMToken,
              let endpoint = endpoint else { return }
        post(token: token, endpoint: endpoint)
    }

    // MARK: - Networking

    private static func post(token: String, endpoint: URL) {
        var request = URLRequest(url: endpoint)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.timeoutInterval = 20

        guard let body = try? JSONSerialization.data(withJSONObject: payload(token: token)) else { return }
        request.httpBody = body

        isPending = true
        URLSession.shared.dataTask(with: request) { _, response, error in
            let status = (response as? HTTPURLResponse)?.statusCode ?? -1
            guard error == nil, (200..<300).contains(status) else {
                // Leave `isPending` set: retryPendingIfNeeded() picks it up on next foreground.
                #if DEBUG
                print("PushTokenSync failed: \(error?.localizedDescription ?? "HTTP \(status)")")
                #endif
                return
            }
            lastSyncedFingerprint = fingerprint(token: token, endpoint: endpoint)
            isPending = false
        }.resume()
    }

    private static func payload(token: String) -> [String: Any] {
        let info = Bundle.main.infoDictionary
        return [
            "fcm_token": token,
            "platform": "ios",
            "bundle_id": Bundle.main.bundleIdentifier ?? "",
            "app_version": info?["CFBundleShortVersionString"] as? String ?? "",
            "build": info?["CFBundleVersion"] as? String ?? "",
            "os_version": UIDevice.current.systemVersion,
            "locale": Locale.current.identifier,
            // Lets the backend tell a sandbox token from a production one, which is the single
            // most common cause of "the send returned 200 but nothing arrived".
            "apns_environment": apnsEnvironment
        ]
    }

    // MARK: - Configuration

    private static var endpoint: URL? {
        let raw = RemoteConfigManager.shared.pushTokenSyncEndpoint
            .trimmingCharacters(in: .whitespacesAndNewlines)
        guard !raw.isEmpty, let url = URL(string: raw), url.scheme == "https" else { return nil }
        return url
    }

    /// Reads `aps-environment` out of the embedded provisioning profile. Debug and TestFlight
    /// builds are sandbox; App Store builds ship no embedded profile and are production.
    private static let apnsEnvironment: String = {
        #if targetEnvironment(simulator)
        // The Simulator ships no embedded profile, but its tokens are sandbox — without this the
        // field would report "production" and cause exactly the mislabeling it exists to prevent.
        return "sandbox"
        #else
        guard let path = Bundle.main.path(forResource: "embedded", ofType: "mobileprovision"),
              let data = try? Data(contentsOf: URL(fileURLWithPath: path)),
              let text = String(data: data, encoding: .isoLatin1),
              let range = text.range(of: "<key>aps-environment</key>") else {
            return "production"
        }
        return text[range.upperBound...].prefix(120).contains("development") ? "sandbox" : "production"
        #endif
    }()

    // MARK: - State

    private static func fingerprint(token: String, endpoint: URL) -> String {
        "\(endpoint.absoluteString)|\(token)"
    }

    private static var lastSyncedFingerprint: String? {
        get { UserDefaults.group.string(forKey: Constants.pushTokenSyncFingerprint.rawValue) }
        set { UserDefaults.group.set(newValue, forKey: Constants.pushTokenSyncFingerprint.rawValue) }
    }

    private static var isPending: Bool {
        get { UserDefaults.group.bool(forKey: Constants.pushTokenSyncPending.rawValue) }
        set { UserDefaults.group.set(newValue, forKey: Constants.pushTokenSyncPending.rawValue) }
    }
}
