//
//  WhatsNewPromoTests.swift
//  NumPadTests
//

import XCTest
@testable import NumPad

final class WhatsNewPromoTests: XCTestCase {

    func test_shouldShowKeyboardPromo_untilCompletedOrDismissed() {
        let current = "2026-07-features"
        XCTAssertTrue(WhatsNewPromo.shouldShowKeyboardPromo(
            completedCampaignID: "", dismissedCampaignID: "", current: current))
        XCTAssertFalse(WhatsNewPromo.shouldShowKeyboardPromo(
            completedCampaignID: current, dismissedCampaignID: "", current: current))
        XCTAssertFalse(WhatsNewPromo.shouldShowKeyboardPromo(
            completedCampaignID: "", dismissedCampaignID: current, current: current))
    }

    func test_shouldShowKeyboardPromo_reappearsOnCampaignBump() {
        XCTAssertTrue(WhatsNewPromo.shouldShowKeyboardPromo(
            completedCampaignID: "2026-07-features",
            dismissedCampaignID: "2026-07-features",
            current: "2026-10-features"))
    }

    func test_featuresGuideURL_isProductionRoute() {
        let url = WhatsNewPromo.featuresGuideURL
        XCTAssertEqual(url.scheme, "numpad")
        XCTAssertEqual(url.host, "features-guide")
        XCTAssertEqual(
            URLComponents(url: url, resolvingAgainstBaseURL: false)?
                .queryItems?.first { $0.name == "source" }?.value,
            "keyboard_promo")
    }

    func test_campaignIDs_stayInSync() {
        XCTAssertEqual(WhatsNewPromo.currentCampaignID, WhatsNewCampaign.currentCampaignID)
    }
}
