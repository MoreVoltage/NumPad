//
//  WhatsNewCampaignTests.swift
//  NumPadTests
//

import XCTest
@testable import NumPad

final class WhatsNewCampaignTests: XCTestCase {

    func test_shouldShowWizard_whenCampaignDiffers() {
        XCTAssertTrue(WhatsNewCampaign.shouldShowWizard(lastCampaignID: "", current: "2026-07-features"))
        XCTAssertTrue(WhatsNewCampaign.shouldShowWizard(lastCampaignID: "old", current: "2026-07-features"))
        XCTAssertFalse(WhatsNewCampaign.shouldShowWizard(lastCampaignID: "2026-07-features", current: "2026-07-features"))
    }

    func test_shouldShowWizard_campaignBumpReShows() {
        let previous = "2026-07-features"
        let next = "2026-10-features"
        XCTAssertFalse(WhatsNewCampaign.shouldShowWizard(lastCampaignID: previous, current: previous))
        XCTAssertTrue(WhatsNewCampaign.shouldShowWizard(lastCampaignID: previous, current: next))
    }

    func test_shouldPromptReview_requiresOpenStampAndDelay() {
        let opened = Date(timeIntervalSince1970: 1_000_000)
        XCTAssertFalse(WhatsNewCampaign.shouldPromptReview(openedAt: nil, now: opened, alreadyPrompted: false))
        XCTAssertFalse(WhatsNewCampaign.shouldPromptReview(
            openedAt: opened,
            now: opened.addingTimeInterval(23 * 3600),
            alreadyPrompted: false))
        XCTAssertTrue(WhatsNewCampaign.shouldPromptReview(
            openedAt: opened,
            now: opened.addingTimeInterval(24 * 3600),
            alreadyPrompted: false))
        XCTAssertTrue(WhatsNewCampaign.shouldPromptReview(
            openedAt: opened,
            now: opened.addingTimeInterval(25 * 3600),
            alreadyPrompted: false))
        XCTAssertFalse(WhatsNewCampaign.shouldPromptReview(
            openedAt: opened,
            now: opened.addingTimeInterval(25 * 3600),
            alreadyPrompted: true))
    }

    func test_reviewDelay_is24Hours() {
        XCTAssertEqual(WhatsNewCampaign.reviewDelay, 24 * 3600)
    }

    func test_shouldOfferPreprompt() {
        XCTAssertTrue(WhatsNewCampaign.shouldOfferPreprompt(prepromptShown: false, authDetermined: false))
        XCTAssertFalse(WhatsNewCampaign.shouldOfferPreprompt(prepromptShown: true, authDetermined: false))
        XCTAssertFalse(WhatsNewCampaign.shouldOfferPreprompt(prepromptShown: false, authDetermined: true))
    }

    func test_shouldPrepareCampaign_oncePerCampaignID() {
        XCTAssertTrue(WhatsNewCampaign.shouldPrepareCampaign(preparedCampaignID: "", current: "a"))
        XCTAssertTrue(WhatsNewCampaign.shouldPrepareCampaign(preparedCampaignID: "a", current: "b"))
        XCTAssertFalse(WhatsNewCampaign.shouldPrepareCampaign(preparedCampaignID: "b", current: "b"))
    }

    func test_pendingAction_mapsNotificationIdentifiers() {
        XCTAssertEqual(
            WhatsNewCampaign.pendingAction(forNotificationIdentifier: WhatsNewCampaign.featuresNotificationID),
            .features)
        XCTAssertEqual(
            WhatsNewCampaign.pendingAction(forNotificationIdentifier: WhatsNewCampaign.reviewNotificationID),
            .review)
        XCTAssertNil(WhatsNewCampaign.pendingAction(forNotificationIdentifier: "other"))
    }
}
