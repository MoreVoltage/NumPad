//
//  OwnerUXWaveBUITests.swift
//  NumPadUITests
//
//  Wave B pixel record: Studio chrome on the Features/Help destinations (NP-UX-B1), the one-shot
//  ready hero (NP-UX-B2) and the rewritten Typing & Behavior page (NP-UX-B3).
//

import XCTest

final class OwnerUXWaveBUITests: XCTestCase {

    // MARK: - NP-UX-B2 · ready confirmation appears once

    func test_readyHeroAppearsOnFirstCompletedSetupThenGoesQuiet() {
        let first = launchNumPad(additionalLaunchArguments: ["-debugStudioKeyboardReady", "1"])
        let hero = studioElement(in: first, identifier: "studio.keyboard.status")
        XCTAssertTrue(hero.waitForExistence(timeout: 10), "The first completed setup must be confirmed.")
        attachScreenshot(named: "np-ux-b2-ready-first-launch")
        first.terminate()

        // Same app-group state, second launch: the confirmation is stale news now.
        let second = launchNumPad(
            resetAppGroup: false,
            additionalLaunchArguments: ["-debugStudioKeyboardReady", "1"]
        )
        XCTAssertTrue(
            studioElement(in: second, identifier: "studio.keyboard.try-it").waitForExistence(timeout: 10),
            "The Keyboard hub must still load on the second launch."
        )
        attachScreenshot(named: "np-ux-b2-ready-second-launch")
        XCTAssertFalse(
            second.descendants(matching: .any)
                .matching(NSPredicate(format: "identifier == %@", "studio.keyboard.status"))
                .firstMatch.exists,
            "The ready hero must be quiet once it has been seen."
        )
    }

    func test_unfinishedSetupStillShowsRepairEveryLaunch() {
        let app = launchNumPad(additionalLaunchArguments: ["-debugStudioKeyboardReady", "0"])
        let hero = studioElement(in: app, identifier: "studio.keyboard.status")
        XCTAssertTrue(hero.waitForExistence(timeout: 10))
        XCTAssertTrue(studioElement(in: app, identifier: "studio.keyboard.openSetup").exists)
        attachScreenshot(named: "np-ux-b2-needs-setup")
    }

    // MARK: - NP-UX-B1/B3 · the destinations people actually reach

    func test_typingAndBehaviourShowsFiveDescribedRowsAndNoDuplicates() {
        let app = launchNumPad()
        openFeature(identifier: "studio.features.calculator", in: app)

        XCTAssertTrue(
            studioElement(in: app, identifier: "typing-behavior").waitForExistence(timeout: 5),
            "Typing & Behavior must be reachable from the Features hub."
        )
        attachScreenshot(named: "np-ux-b3-typing-behavior")

        for shown in ["repurposeNextKey", "inlineCalculator", "liveMathPreview", "smartPackDefaulting", "resultTape"] {
            XCTAssertTrue(
                studioElement(in: app, identifier: "typing-behavior.\(shown)").waitForExistence(timeout: 3),
                "\(shown) must be on the page."
            )
        }
        for removed in ["haptics", "keyClickSound", "cursorControls"] {
            XCTAssertFalse(
                app.descendants(matching: .any)
                    .matching(NSPredicate(format: "identifier == %@", "typing-behavior.\(removed)"))
                    .firstMatch.exists,
                "\(removed) is owned by Size & Feel and must not appear here too."
            )
        }
    }

    func test_snippetsUsesStudioChrome() {
        let app = launchNumPad()
        openFeature(identifier: "studio.features.reusable-text", in: app)
        XCTAssertTrue(studioElement(in: app, identifier: "snippets").waitForExistence(timeout: 5))
        attachScreenshot(named: "np-ux-b1-snippets")
    }

    func test_helpDestinationsUseStudioChrome() {
        let app = launchNumPad()
        app.tabBars.buttons.element(boundBy: 2).tap()

        let privacy = studioElement(in: app, identifier: "studio.help.privacy")
        XCTAssertTrue(privacy.waitForExistence(timeout: 10))
        privacy.tap()
        XCTAssertTrue(studioElement(in: app, identifier: "privacy").waitForExistence(timeout: 5))
        attachScreenshot(named: "np-ux-b1-privacy")
        app.navigationBars.buttons.firstMatch.tap()

        let guide = studioElement(in: app, identifier: "studio.help.guide")
        XCTAssertTrue(guide.waitForExistence(timeout: 5))
        guide.tap()
        XCTAssertTrue(studioElement(in: app, identifier: "features-guide").waitForExistence(timeout: 5))
        attachScreenshot(named: "np-ux-b1-features-guide")
    }

    // MARK: - Helpers

    private func openFeature(identifier: String, in app: XCUIApplication) {
        app.tabBars.buttons.element(boundBy: 1).tap()
        let row = studioElement(in: app, identifier: identifier)
        XCTAssertTrue(row.waitForExistence(timeout: 10))
        row.tap()
    }

    private func studioElement(in app: XCUIApplication, identifier: String) -> XCUIElement {
        let element = app.descendants(matching: .any).matching(
            NSPredicate(format: "identifier == %@", identifier)
        ).firstMatch
        for _ in 0..<5 where !element.exists {
            app.swipeUp()
        }
        return element
    }
}
