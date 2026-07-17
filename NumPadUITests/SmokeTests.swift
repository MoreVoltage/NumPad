//
//  SmokeTests.swift
//  NumPadUITests
//
//  A minimal trial test used to verify the NumPadUITests target itself — build settings, scheme
//  wiring, and app installation on the simulator — before the full test matrix is written. Kept
//  around afterwards as a cheap sanity check for the harness.
//
//  Also home to the Onboarding 2.0 smoke coverage (docs/plans/2026-07-16-onboarding-spectacle-plan.md
//  §Phase 6: "extend NumPadUITests smoke — each step reachable/skippable"). The 5-step rev-3 flow is
//  WOW -> PACKS -> LOOK -> ENABLE -> TRY IT; every step now shows unconditionally (the PACKS
//  showcase replaced the conditionally-present FREE PACK claim). Each onboarding test launches with
//  `-debugRoute "onboarding?fresh=1"`, which resets the one-shot `onboardingShown` flag and
//  presents the wizard after launch settles — so these run deterministically regardless of test
//  order or whether the simulator was freshly erased (no more XCTSkip ladders or
//  uninstall-between-runs). `-skipOnboarding` (the launchNumPad default) keeps the ORGANIC
//  first-run presentation out of the way so the replay route is the only wizard on screen.
//

import XCTest

final class SmokeTests: XCTestCase {

    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    func testAppLaunches() throws {
        let app = launchNumPad()
        XCTAssertEqual(app.state, .runningForeground)
        attachScreenshot(named: "00-smoke-launch")
    }

    /// Shared launch for every onboarding smoke: un-entitled, with the fresh replay route making
    /// the wizard appear deterministically after the splash/launch sequence settles, and the
    /// calm-for-UITest switch keeping every step queryable (static loops, no missions auto-focus).
    /// The replay route also suppresses ENABLE's auto-advance, so the step is assertable even on
    /// simulators where the NumPad keyboard is already enabled (this one, after any E2E run).
    private func launchOnboarding() -> XCUIApplication {
        launchNumPad(calmOnboarding: true, debugRoutes: ["entitle?pro=0", "onboarding?fresh=1"])
    }

    // MARK: - Onboarding: happy path (browse packs, confirm the look, reach ENABLE)

    /// WOW -> (PACKS, continued past) -> (LOOK, confirmed via "Continue") -> ENABLE. Every step is
    /// asserted present — the replay route makes the whole flow deterministic.
    func testOnboardingHappyPath_packsAndLookReachEnable() throws {
        let app = launchOnboarding()
        // Capture WOW after it actually presents (launch shows the splash first) but before the
        // helper taps Continue — after the tap this would show PACKS.
        _ = app.buttons["onboarding.wow.continue"].waitForExistence(timeout: 10)
        attachScreenshot(named: "onboarding-01-wow")
        try tapOnboardingWowContinueOrSkip(app)

        // PACKS: the showcase grid always shows; Continue advances without opening any demo.
        let packsContinue = app.buttons["onboarding.packs.continue"]
        XCTAssertTrue(packsContinue.waitForExistence(timeout: 10), "Onboarding PACKS step never appeared")
        attachScreenshot(named: "onboarding-02-packs")
        packsContinue.tap()

        let lookContinue = app.buttons["onboarding.look.continue"]
        XCTAssertTrue(lookContinue.waitForExistence(timeout: 10), "Onboarding LOOK step never appeared")
        attachScreenshot(named: "onboarding-03-look")
        lookContinue.tap()

        XCTAssertTrue(app.buttons["onboarding.enable.openSettings"].waitForExistence(timeout: 10),
                      "Onboarding ENABLE step never appeared")
        XCTAssertTrue(app.buttons["onboarding.skip"].exists, "Skip control missing on the ENABLE step")
        attachScreenshot(named: "onboarding-04-enable")
    }

    // MARK: - Onboarding: a pack demo opens in place and Continue still advances

    /// Tapping a pack card swaps the grid for that pack's "in action" demo; "Back to packs"
    /// returns to the grid; Continue advances to LOOK from the demo state too.
    func testOnboardingPackDemo_opensAndContinuesToLook() throws {
        let app = launchOnboarding()
        try tapOnboardingWowContinueOrSkip(app)

        let financeCard = app.buttons["onboarding.packs.card.finance"]
        XCTAssertTrue(financeCard.waitForExistence(timeout: 10), "PACKS grid (finance card) never appeared")
        attachScreenshot(named: "onboarding-demo-01-grid")
        financeCard.tap()

        // Demo state: the back link only exists there.
        let backToPacks = app.buttons["onboarding.packs.back"]
        XCTAssertTrue(backToPacks.waitForExistence(timeout: 5),
                      "Pack demo never appeared after tapping the finance card")
        attachScreenshot(named: "onboarding-demo-02-finance")

        // Round-trip back to the grid, into a second demo, then Continue from the demo state.
        backToPacks.tap()
        let cookingCard = app.buttons["onboarding.packs.card.cooking"]
        XCTAssertTrue(cookingCard.waitForExistence(timeout: 5), "Grid never returned from the demo state")
        cookingCard.tap()
        XCTAssertTrue(app.buttons["onboarding.packs.back"].waitForExistence(timeout: 5),
                      "Second pack demo never appeared")
        app.buttons["onboarding.packs.continue"].tap()

        XCTAssertTrue(app.buttons["onboarding.look.continue"].waitForExistence(timeout: 10),
                      "Onboarding LOOK step never appeared after continuing from a pack demo")
        attachScreenshot(named: "onboarding-demo-03-look")
    }

    // MARK: - Onboarding: deferring ENABLE reaches MISSIONS without faking enablement

    /// "I'll do this later" on ENABLE must advance to the missions (TRY IT) step — deferral is a
    /// graceful exit, not a dead end (the Home Instructions row remains the standing recovery
    /// path). Also captures the missions screen for visual review; the finish build-up itself
    /// needs real keyboard enablement plus all three missions, which UITest land can't drive
    /// deterministically yet.
    func testOnboardingDeferEnableReachesMissions() throws {
        let app = launchOnboarding()
        try tapOnboardingWowContinueOrSkip(app)

        let packsContinue = app.buttons["onboarding.packs.continue"]
        XCTAssertTrue(packsContinue.waitForExistence(timeout: 10), "Onboarding PACKS step never appeared")
        packsContinue.tap()
        let lookContinue = app.buttons["onboarding.look.continue"]
        XCTAssertTrue(lookContinue.waitForExistence(timeout: 10), "Onboarding LOOK step never appeared")
        lookContinue.tap()

        let enableLater = app.buttons["onboarding.enable.later"]
        XCTAssertTrue(enableLater.waitForExistence(timeout: 10), "Onboarding ENABLE step never appeared")
        enableLater.tap()

        XCTAssertTrue(app.textFields["onboarding.tryIt.textField"].waitForExistence(timeout: 10),
                      "Missions (TRY IT) step never appeared after deferring ENABLE")
        attachScreenshot(named: "onboarding-05-missions")
        app.buttons["onboarding.tryIt.done"].tap()
    }
}
