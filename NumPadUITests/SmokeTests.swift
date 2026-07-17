//
//  SmokeTests.swift
//  NumPadUITests
//
//  A minimal trial test used to verify the NumPadUITests target itself — build settings, scheme
//  wiring, and app installation on the simulator — before the full test matrix is written. Kept
//  around afterwards as a cheap sanity check for the harness.
//
//  Also home to the Onboarding 2.0 smoke coverage (docs/plans/2026-07-16-onboarding-spectacle-plan.md
//  §Phase 6: "extend NumPadUITests smoke — each step reachable/skippable"). The 5-step flow is
//  WOW -> FREE PACK -> LOOK -> ENABLE -> TRY IT, where FREE PACK only appears when the claim offer
//  is active (fresh un-entitled install, RC on) — see `OnboardingStep.nextStep(after:freePackOfferActive:)`.
//  None of WOW/FREE PACK's gating state can be forced deterministically from UITest land (no debug
//  route resets the one-shot `onboardingShown`/`claimedFreePack` app-group flags, or live keyboard
//  enablement), so every onboarding test here treats each gate as conditional-existence: tap through
//  if present, otherwise treat it as already resolved/skipped by the container. See
//  `tapOnboardingWowContinueOrSkip` (UITestSupport.swift) for the full reasoning on why WOW itself
//  needs the same treatment.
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

    // MARK: - Onboarding: happy path (skip the claim, confirm the look, reach ENABLE)

    /// WOW -> (FREE PACK, skipped via "Decide later") -> (LOOK, confirmed via "Continue") -> ENABLE.
    /// Mirrors the pre-5-step smoke's shape (reach WOW, continue, land on ENABLE) with the two new
    /// steps spliced in between, each handled by conditional existence rather than assumed present.
    func testOnboardingHappyPath_laterAndContinueReachEnable() throws {
        let app = launchNumPad(skipOnboarding: false, debugRoutes: ["entitle?pro=0"])
        // Capture WOW after it actually presents (launch shows the splash first) but before the
        // helper taps Continue — after the tap this would show FREE PACK.
        _ = app.buttons["onboarding.wow.continue"].waitForExistence(timeout: 10)
        attachScreenshot(named: "onboarding-01-wow")
        try tapOnboardingWowContinueOrSkip(app)

        // FREE PACK: tap "Decide later" only if the claim offer is active this run — deterministic,
        // no entitlement state needed either way.
        let freePackLater = app.buttons["onboarding.freePack.later"]
        if freePackLater.waitForExistence(timeout: 5) {
            attachScreenshot(named: "onboarding-02-freePack")
            freePackLater.tap()
        }

        // LOOK: same conditional-existence pattern. In practice it always follows FREE PACK once the
        // container resolves past it, but this stays defensive rather than assuming that ordering.
        let lookContinue = app.buttons["onboarding.look.continue"]
        if lookContinue.waitForExistence(timeout: 5) {
            attachScreenshot(named: "onboarding-03-look")
            lookContinue.tap()
        }

        // ENABLE: reached the same way this smoke always ended up here — unchanged assertion, "skip"
        // still present (existing identifier preserved at every step).
        XCTAssertTrue(app.buttons["onboarding.enable.openSettings"].waitForExistence(timeout: 10),
                      "Onboarding ENABLE step never appeared")
        XCTAssertTrue(app.buttons["onboarding.skip"].exists, "Skip control missing on the ENABLE step")
        attachScreenshot(named: "onboarding-04-enable")
    }

    // MARK: - Onboarding: claim a free pack advances straight to LOOK

    /// Selecting a pack card and claiming it on FREE PACK should advance the flow to LOOK, same as
    /// tapping "Decide later" does. `XCTSkip`s gracefully (rather than failing) when FREE PACK never
    /// appears this run — e.g. an earlier test already claimed the one-shot free pack on this
    /// simulator's install, the RC switch is off, or the account is Pro/grandfathered — since none of
    /// that entitlement state can be forced from UITest land.
    func testOnboardingClaimFreePack_advancesToLook() throws {
        let app = launchNumPad(skipOnboarding: false, debugRoutes: ["entitle?pro=0"])
        try tapOnboardingWowContinueOrSkip(app)

        let financeCard = app.buttons["onboarding.freePack.card.finance"]
        guard financeCard.waitForExistence(timeout: 5) else {
            throw XCTSkip("FREE PACK step did not appear this run (claim offer inactive: already " +
                          "claimed on this install, RC switch off, or Pro/grandfathered) — cannot " +
                          "force claim-offer state from UITest land.")
        }
        attachScreenshot(named: "onboarding-claim-01-freePack")
        financeCard.tap()

        let claimButton = app.buttons["onboarding.freePack.claim"]
        XCTAssertTrue(claimButton.waitForExistence(timeout: 5),
                      "Claim button never appeared after selecting a pack card")
        XCTAssertTrue(claimButton.isEnabled, "Claim button should enable once a pack card is selected")
        claimButton.tap()

        XCTAssertTrue(app.buttons["onboarding.look.continue"].waitForExistence(timeout: 10),
                      "Onboarding LOOK step never appeared after claiming a pack")
        attachScreenshot(named: "onboarding-claim-02-look")
    }

    // MARK: - Onboarding: deferring ENABLE reaches MISSIONS without faking enablement

    /// "I'll do this later" on ENABLE must advance to the missions (TRY IT) step — deferral is a
    /// graceful exit, not a dead end (the Home Instructions row remains the standing recovery
    /// path). Also captures the missions screen for visual review; the finish build-up itself
    /// needs real keyboard enablement plus all three missions, which UITest land can't drive
    /// deterministically yet.
    func testOnboardingDeferEnableReachesMissions() throws {
        let app = launchNumPad(skipOnboarding: false, debugRoutes: ["entitle?pro=0"])
        try tapOnboardingWowContinueOrSkip(app)

        let freePackLater = app.buttons["onboarding.freePack.later"]
        if freePackLater.waitForExistence(timeout: 5) { freePackLater.tap() }
        let lookContinue = app.buttons["onboarding.look.continue"]
        if lookContinue.waitForExistence(timeout: 5) { lookContinue.tap() }

        let enableLater = app.buttons["onboarding.enable.later"]
        guard enableLater.waitForExistence(timeout: 10) else {
            throw XCTSkip("ENABLE step did not appear this run (onboarding already consumed on this install).")
        }
        enableLater.tap()

        XCTAssertTrue(app.textFields["onboarding.tryIt.textField"].waitForExistence(timeout: 10),
                      "Missions (TRY IT) step never appeared after deferring ENABLE")
        attachScreenshot(named: "onboarding-05-missions")
        app.buttons["onboarding.tryIt.done"].tap()
    }
}
