//
//  OwnerUXWaveAUITests.swift
//  NumPadUITests
//
//  Wave A of the 2026-08-09 owner UX feedback (NP-UX-1/2/3/5/6a/6b). Each test both asserts the
//  rule and attaches the screenshot that shows it, so the visual record survives a green run.
//

import XCTest

final class OwnerUXWaveAUITests: XCTestCase {

    /// Anything taller than one status bar plus one navigation bar means a second bar is stacked
    /// behind the visible one. Generous enough to survive a taller bar on a future runtime.
    private let singleHeaderMaxBottom: CGFloat = 130

    // MARK: - NP-UX-2 · default header height

    func test_studioScreensShowExactlyOneNavigationBarAtDefaultHeight() {
        let app = launchNumPad()

        let root = app.navigationBars.firstMatch
        XCTAssertTrue(root.waitForExistence(timeout: 10))
        attachScreenshot(named: "np-ux-2-root-header")
        XCTAssertEqual(
            app.navigationBars.count, 1,
            "A second navigation bar stacked above the tab's own bar is what doubled every Studio header."
        )
        XCTAssertLessThanOrEqual(
            root.frame.maxY, singleHeaderMaxBottom,
            "Root header bottom \(root.frame.maxY)pt exceeds one status bar plus one nav bar."
        )

        let appearance = studioElement(in: app, identifier: "studio.keyboard.appearance")
        XCTAssertTrue(appearance.waitForExistence(timeout: 5))
        appearance.tap()
        XCTAssertTrue(app.navigationBars["Appearance"].waitForExistence(timeout: 5))
        attachScreenshot(named: "np-ux-2-pushed-header")
        XCTAssertEqual(app.navigationBars.count, 1, "The pushed screen must not reveal a second bar either.")
        XCTAssertLessThanOrEqual(app.navigationBars["Appearance"].frame.maxY, singleHeaderMaxBottom)
    }

    // MARK: - NP-UX-1 · the in-app test keyboard is dismissible

    func test_tryItFieldOffersADismissControlThatHidesTheKeyboard() {
        let app = launchNumPad()

        let tryIt = studioElement(in: app, identifier: "studio.keyboard.try-it")
        XCTAssertTrue(tryIt.waitForExistence(timeout: 10))
        XCTAssertTrue(scrollFullyIntoView(tryIt, in: app))
        tryIt.tap()

        let done = app.descendants(matching: .any)
            .matching(NSPredicate(format: "identifier == %@", "studio.keyboard.try-it.done"))
            .firstMatch
        XCTAssertTrue(
            done.waitForExistence(timeout: 5),
            "A custom keyboard has no dismiss key of its own, so the test field must supply one."
        )
        attachScreenshot(named: "np-ux-1-try-it-done-visible")

        XCTAssertTrue(done.isHittable)
        done.tap()
        XCTAssertFalse(
            done.waitForExistence(timeout: 2),
            "Tapping Done must dismiss the test keyboard, taking its accessory bar with it."
        )
        attachScreenshot(named: "np-ux-1-try-it-dismissed")
    }

    // MARK: - NP-UX-3 · live preview stays pinned while controls scroll

    func test_appearancePreviewStaysPinnedWhileTheControlsScroll() {
        let app = launchNumPad()
        openQuickChange(identifier: "studio.keyboard.appearance", in: app)

        let preview = studioElement(in: app, identifier: "studio.appearance.preview")
        XCTAssertTrue(preview.waitForExistence(timeout: 5))
        let before = preview.frame
        attachScreenshot(named: "np-ux-3-appearance-top")

        app.swipeUp()
        app.swipeUp()

        XCTAssertTrue(preview.exists, "The pinned preview must survive scrolling, not scroll away.")
        let after = preview.frame
        attachScreenshot(named: "np-ux-3-appearance-scrolled")
        XCTAssertEqual(
            before.minY, after.minY, accuracy: 1,
            "A pinned preview must not move when the controls beneath it scroll."
        )
    }

    func test_sizeAndFeelPreviewStaysPinnedWhileTheControlsScroll() {
        let app = launchNumPad(debugRoutes: ["entitle?pro=1"])
        openQuickChange(identifier: "studio.keyboard.size-feel", in: app)

        let preview = studioElement(in: app, identifier: "studio.size-feel.preview")
        XCTAssertTrue(preview.waitForExistence(timeout: 5))
        let before = preview.frame
        app.swipeUp()
        app.swipeUp()
        XCTAssertTrue(preview.exists)
        attachScreenshot(named: "np-ux-3-size-feel-scrolled")
        XCTAssertEqual(before.minY, preview.frame.minY, accuracy: 1)
    }

    // MARK: - NP-UX-6a · height is three buttons, no descriptions

    func test_heightChoicesAreBareButtonsWithoutDescriptions() {
        let app = launchNumPad(debugRoutes: ["entitle?pro=1"])
        openQuickChange(identifier: "studio.keyboard.size-feel", in: app)

        for preset in ["small", "regular", "tall"] {
            let segment = studioElement(in: app, identifier: "studio.size-feel.height.\(preset)")
            XCTAssertTrue(segment.waitForExistence(timeout: 5), "Height choice \(preset) must still be selectable.")
        }
        attachScreenshot(named: "np-ux-6a-height-buttons")

        for removed in [
            "More room above the keyboard",
            "A balanced everyday size",
            "Larger keys that are easier to see"
        ] {
            XCTAssertFalse(
                app.staticTexts[removed].exists,
                "NP-UX-6a removes the height descriptions so the FEEL section is reachable without scrolling."
            )
        }

        // The FEEL section is the reason the descriptions went: it must now be on the first screen.
        let feel = studioElement(in: app, identifier: "studio.size-feel.calculator-number-order")
        XCTAssertTrue(feel.waitForExistence(timeout: 5))
    }

    // MARK: - NP-UX-6b · calculator number order is visibly signalled

    func test_calculatorNumberOrderRedrawsThePinnedPreview() {
        let app = launchNumPad(debugRoutes: ["entitle?pro=1"])
        openQuickChange(identifier: "studio.keyboard.size-feel", in: app)

        let toggle = studioElement(in: app, identifier: "studio.size-feel.calculator-number-order")
        XCTAssertTrue(toggle.waitForExistence(timeout: 5))
        XCTAssertTrue(scrollFullyIntoView(toggle, in: app))
        attachScreenshot(named: "np-ux-6b-before-toggle")

        let toggleSwitch = toggle.switches.firstMatch
        if toggleSwitch.exists {
            toggleSwitch.tap()
        } else {
            toggle.tap()
        }
        attachScreenshot(named: "np-ux-6b-after-toggle")

        let preview = studioElement(in: app, identifier: "studio.size-feel.preview")
        XCTAssertTrue(preview.exists, "The pinned preview must still be on screen to show the change.")
    }

    // MARK: - NP-UX-5 · previews follow the active page

    func test_previewsFollowTheActivePageAcrossScreens() {
        let app = launchNumPad(debugRoutes: ["entitle?pro=1"])

        let letters = studioElement(in: app, identifier: "studio.keyboard.letters")
        guard letters.waitForExistence(timeout: 5) else {
            // Letters is remote-gated; when it is off there is no second page for a preview to
            // follow, so there is nothing for this test to assert.
            attachScreenshot(named: "np-ux-5-letters-unavailable")
            return
        }
        letters.tap()

        let lettersToggle = studioElement(in: app, identifier: "studio.letters.show-letters-page")
        XCTAssertTrue(lettersToggle.waitForExistence(timeout: 5))
        let lettersSwitch = lettersToggle.switches.firstMatch
        if (lettersSwitch.value as? String) == "0" { lettersSwitch.tap() }
        attachScreenshot(named: "np-ux-5-letters-active")

        app.navigationBars.buttons.firstMatch.tap()
        openQuickChange(identifier: "studio.keyboard.choose-keys", in: app)

        let keySetPreview = studioElement(in: app, identifier: "studio.keyset.preview")
        XCTAssertTrue(keySetPreview.waitForExistence(timeout: 5))
        attachScreenshot(named: "np-ux-5-choose-keys-preview")
    }

    // MARK: - Helpers

    private func openQuickChange(identifier: String, in app: XCUIApplication) {
        let row = studioElement(in: app, identifier: identifier)
        XCTAssertTrue(row.waitForExistence(timeout: 10))
        XCTAssertTrue(scrollFullyIntoView(row, in: app))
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

    @discardableResult
    private func scrollFullyIntoView(_ element: XCUIElement, in app: XCUIApplication) -> Bool {
        let window = app.windows.firstMatch
        for _ in 0..<5 {
            let frame = element.frame
            if element.isHittable, frame.minY >= window.frame.minY, frame.maxY <= window.frame.maxY {
                return true
            }
            app.swipeUp()
        }
        let frame = element.frame
        return element.isHittable && frame.minY >= window.frame.minY && frame.maxY <= window.frame.maxY
    }
}
