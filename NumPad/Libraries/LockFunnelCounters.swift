//
//  LockFunnelCounters.swift
//  NumPad / Keyboard
//
//  Shared (both targets). O(1), allocation-free counters the keyboard extension bumps for the
//  paywall lock funnel, since the extension has no Firebase. The app reads + zeroes them on every
//  foreground and logs a single aggregated `keyboard_lock_funnel` analytics event when any counter
//  is non-zero, so a burst of extension activity is never reported more than once.
//

import Foundation

enum LockFunnelCounters {
    @UserDefault(key: Constants.lockImpressions.rawValue, defaultValue: 0, userDefaults: .group)
    static var lockImpressions: Int
    @UserDefault(key: Constants.lockedKeyTaps.rawValue, defaultValue: 0, userDefaults: .group)
    static var lockedKeyTaps: Int
    @UserDefault(key: Constants.storeDeeplinkOpens.rawValue, defaultValue: 0, userDefaults: .group)
    static var storeDeeplinkOpens: Int

    // MARK: - Extension side (increment only; called from the keyboard's UI/tap handling)

    static func incrementLockImpressions() {
        #if DEBUG
        lockImpressions += 1
        #endif
    }
    static func incrementLockedKeyTaps() {
        #if DEBUG
        lockedKeyTaps += 1
        #endif
    }
    static func incrementStoreDeeplinkOpens() {
        #if DEBUG
        storeDeeplinkOpens += 1
        #endif
    }

    // MARK: - App side (read + flush)

    /// A point-in-time read of the three counters — pure and unit-testable without touching
    /// UserDefaults.
    struct Snapshot: Equatable {
        let lockImpressions: Int
        let lockedKeyTaps: Int
        let storeDeeplinkOpens: Int

        var hasActivity: Bool { lockImpressions > 0 || lockedKeyTaps > 0 || storeDeeplinkOpens > 0 }
        var analyticsAttributes: [String: Any] {
            ["lock_impressions": lockImpressions, "locked_key_taps": lockedKeyTaps, "store_deeplink_opens": storeDeeplinkOpens]
        }
    }

    /// Clear aggregate values left by older builds. Never send keyboard events off device.
    static func discardLegacyCounts() {
        if lockImpressions != 0 { lockImpressions = 0 }
        if lockedKeyTaps != 0 { lockedKeyTaps = 0 }
        if storeDeeplinkOpens != 0 { storeDeeplinkOpens = 0 }
    }
}
