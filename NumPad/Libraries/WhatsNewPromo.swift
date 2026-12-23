//
//  WhatsNewPromo.swift
//  NumPad
//
//  Shared What’s New campaign identifiers + keyboard promo chip gates. Compiled into the app
//  and the Keyboard extension so the extension can show/hide the in-keyboard CTA without linking
//  app-only UI (SwiftRater / local-notification scheduling).
//

import Foundation

enum WhatsNewPromo {
    /// Bump in lockstep with `WhatsNewCampaign.currentCampaignID` to re-run the campaign.
    static let currentCampaignID = "2026-07-features"

    /// Deep link the keyboard promo opens. Production route (not DEBUG-only).
    static var featuresGuideURL: URL {
        URL(string: "numpad://features-guide?source=keyboard_promo")!
    }

    /// Campaign ID for which the Features Guide wizard has already been shown.
    @UserDefault(key: Constants.whatsNewCampaignID.rawValue, defaultValue: "", userDefaults: .group)
    static var completedCampaignID: String

    /// Campaign ID for which the user dismissed the in-keyboard promo chip (X).
    @UserDefault(key: Constants.whatsNewChipDismissedCampaignID.rawValue, defaultValue: "", userDefaults: .group)
    static var chipDismissedCampaignID: String

    /// Pure gate — unit-tested. Show the keyboard promo until the wizard completes or the chip is dismissed.
    static func shouldShowKeyboardPromo(completedCampaignID: String,
                                        dismissedCampaignID: String,
                                        current: String = currentCampaignID) -> Bool {
        completedCampaignID != current && dismissedCampaignID != current
    }

    static var shouldShowKeyboardPromo: Bool {
        shouldShowKeyboardPromo(
            completedCampaignID: completedCampaignID,
            dismissedCampaignID: chipDismissedCampaignID)
    }

    /// Hide the keyboard promo for this campaign (does not complete the wizard).
    static func dismissKeyboardPromo() {
        chipDismissedCampaignID = currentCampaignID
    }
}
