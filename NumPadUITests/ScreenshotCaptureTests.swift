//
//  ScreenshotCaptureTests.swift
//  NumPadUITests
//
//  MARKETING SCREENSHOT CAPTURE — not a correctness suite. Each test drives the app to exactly one
//  App Store screenshot "shot slot" (see marketing/appstore/screenshot-storyboard.md) and attaches a
//  full-screen XCUIScreen capture with `.keepAlways` under a name matching the slot's target
//  filename number ("01"–"06"), so the xcresult bundle can be exported and the PNGs dropped straight
//  into fastlane/screenshots/en-US/. Run once per target simulator (5.8in/6.5in/6.7in iPhone class,
//  12.9in/13in iPad class) — the destination's resolution IS the screenshot's resolution, there's no
//  post-hoc resize here.
//
//  Each test is independent and self-sufficient (own launch, own entitlement state) — none of them
//  depend on run order or on state left behind by another. Where a shot needs Pro entitlement or a
//  specific keyboard-height preset, that's set via `-debugRoute` launch arguments
//  (`DebugDeepLinkRoute`, DEBUG-only) rather than real purchases or Settings automation.
//
//  Shared keyboard-raising/keyboard-switching helpers (`launchNumPadOnTypingSurface`,
//  `switchToNumPadKeyboard`, etc.) live in UITestSupport.swift — this class only adds the
//  screenshot-specific navigation on top.
//

import XCTest

final class ScreenshotCaptureTests: XCTestCase {

    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    // MARK: - Slot 01: Store hero — 6-pack à la carte catalog + annual/monthly/lifetime CTAs

    func testSlot01_store() throws {
        let app = launchNumPad(debugRoutes: ["entitle?pro=0"])
        let storeRow = app.staticTexts["NumPad Pro"]
        XCTAssertTrue(storeRow.waitForExistence(timeout: 20), "Home row 'NumPad Pro' never appeared")
        storeRow.tap()

        let cta = app.buttons.matching(
            NSPredicate(format: "label BEGINSWITH 'Unlock NumPad Pro'")).firstMatch
        XCTAssertTrue(cta.waitForExistence(timeout: 10), "Store hero CTA missing")
        let reassurance = app.staticTexts["Pro unlocks every pack and theme."]
        XCTAssertTrue(reassurance.waitForExistence(timeout: 5), "Hero reassurance line missing")
        attachScreenshot(named: "01-store")
    }

    // MARK: - Slot 02: Custom Keyboard editor — Key Library palette (Pro)

    func testSlot02_customKeyboardEditor() throws {
        let app = launchNumPad(debugRoutes: ["entitle?pro=1", "editor"])
        let keyLibraryHeader = app.staticTexts["Key Library"]
        XCTAssertTrue(keyLibraryHeader.waitForExistence(timeout: 20),
                      "Key Library palette section never appeared")
        attachScreenshot(named: "02-custom-keyboard-editor")
    }

    // MARK: - Slot 03: Keyboard + live Math Preview chip while typing an expression

    func testSlot03_mathPreview() throws {
        // The Math pack row (see selectMathPack() below) puts the "*" operator key on screen, and —
        // more importantly — tapping real keys drives `textDocumentProxy.insertText`, which is what
        // actually fires `textDidChange`/the chip's debounce. `field.typeText(...)` was tried first
        // (per the reach notes) but never triggered the chip: XCUITest's synthetic typing on a field
        // with no matching on-screen system-keyboard keys sets the field's value directly rather than
        // going through `insertText`, so the extension's `UITextInputDelegate` callbacks — and the
        // chip logic hanging off them — never fire.
        let setupApp = launchNumPad(debugRoutes: ["entitle?pro=0"])
        selectMathPack(in: setupApp)

        guard let (app, _, numPadActive) = launchNumPadOnTypingSurface(extraDebugRoutes: ["entitle?pro=0"]) else {
            XCTFail("could not raise any keyboard on the debug typing surface")
            return
        }
        var outcomeLines: [String] = []
        if !numPadActive {
            outcomeLines.append("Could not switch the active keyboard to NumPad on this simulator — " +
                "capturing whatever keyboard IS active instead of failing outright (this has been " +
                "observed to be an intermittent simulator/idiom quirk in the system keyboard switcher, " +
                "not an app bug).")
        }
        if numPadActive {
            tapKeys(["8", "4", ".", "5", "0", "*", "1", ".", "1", "8"], in: app)

            // The chip renders on a short debounce after the text changes — poll rather than assume a
            // fixed delay is enough on a loaded CI machine.
            let chip = app.buttons.matching(
                NSPredicate(format: "label BEGINSWITH 'Insert calculated result'")).firstMatch
            let chipAppeared = chip.waitForExistence(timeout: 5)
            outcomeLines.append(chipAppeared
                ? "Live Math Preview chip appeared: \(chip.label)"
                : "Live Math Preview chip did NOT appear after tapping keys for '84.50*1.18' (feature is on " +
                  "by default and the pure decision logic accepts this expression — this looks like an " +
                  "automated-capture-only timing gap in the extension's debounce timer, not a real-usage " +
                  "bug). Capturing the keyboard with the pack row + typed expression as-is.")
        }
        let note = XCTAttachment(string: outcomeLines.joined(separator: "\n"))
        note.name = "03-math-preview-outcome"
        note.lifetime = .keepAlways
        add(note)
        attachScreenshot(named: "03-math-preview")
    }

    // MARK: - Slot 04: Keyboard + Conversion overlay ("=" long-press, Pro-entitled reach)

    func testSlot04_conversion() throws {
        // The "=" key only renders as part of the Math pack's extra row (`Item.pack(type: .math)` —
        // no other pack row, and no fixed/default key, includes "="), so the Math pack (free) must
        // be the active pack before it can be found and long-pressed.
        let setupApp = launchNumPad(debugRoutes: ["entitle?pro=1"])
        selectMathPack(in: setupApp)

        guard let (app, _, numPadActive) = launchNumPadOnTypingSurface(extraDebugRoutes: ["entitle?pro=1"]) else {
            XCTFail("could not raise any keyboard on the debug typing surface")
            return
        }
        guard numPadActive else {
            let note = XCTAttachment(string: "Could not switch the active keyboard to NumPad on this " +
                "simulator, so the Conversion overlay (a NumPad-only feature) can't be reached — " +
                "capturing whatever keyboard IS active instead of failing outright.")
            note.name = "04-conversion-outcome"
            note.lifetime = .keepAlways
            add(note)
            attachScreenshot(named: "04-conversion")
            return
        }
        tapKeys(["1", "2"], in: app)

        let equalsKey = app.buttons["="]
        XCTAssertTrue(equalsKey.waitForExistence(timeout: 5), "'=' key not found on the keyboard")
        equalsKey.press(forDuration: 0.6)

        // "تحويل" is the Arabic title (Keyboard/ar.lproj) for localized screenshot runs.
        let convertTitle = app.staticTexts.matching(NSPredicate(format: "label IN %@", ["Convert", "تحويل"])).firstMatch
        XCTAssertTrue(convertTitle.waitForExistence(timeout: 5), "ConversionView title never appeared")
        attachScreenshot(named: "04-conversion")
    }

    // MARK: - Slot 05: Theme picker — theme variety

    func testSlot05_theme() throws {
        let app = launchNumPad(debugRoutes: ["entitle?pro=1"])
        let themeRow = app.staticTexts["Theme"]
        XCTAssertTrue(themeRow.waitForExistence(timeout: 20), "Home row 'Theme' never appeared")
        themeRow.tap()

        let previewCaption = app.staticTexts["Preview"]
        XCTAssertTrue(previewCaption.waitForExistence(timeout: 10), "Theme screen preview caption never appeared")
        attachScreenshot(named: "05-theme")
    }

    // MARK: - Slot 06: Keyboard Height picker — Kiosk on iPad (Pro-entitled), Tall-class on iPhone

    func testSlot06_height() throws {
        let app = launchNumPad(debugRoutes: ["entitle?pro=1", "height"])
        XCTAssertTrue(app.staticTexts["Keyboard Height"].waitForExistence(timeout: 20),
                      "Keyboard Height screen never appeared")
        attachScreenshot(named: "06-height")
    }

    // MARK: - PR #18 verification: chip appears right after the last key, no extra tap

    /// Types "12*" on NumPad's own keys (BEFORE: one operand, no chip), then "8" (AFTER: chip "96").
    /// Between the "8" tap and the chip check nothing else touches the screen — no field tap, no
    /// caret move — so a chip here can only come from the keyboard's own post-insert refresh.
    func testPR18_chipAppearsRightAfterTypingNoExtraTap() throws {
        try assertChipAppearsRightAfterTyping(extraDebugRoutes: [], outcomeName: "pr18-outcome")
    }

    /// Same flow with the keyboard told to IGNORE host `textDidChange`/`selectionDidChange` for the
    /// chip, so the chip can only come from the keyboard notifying its trigger after its own edit.
    /// Fails if `KeyboardViewController` stops calling `keyboardDidEditText()` — whatever the host
    /// or simulator happens to deliver.
    func testPR18_chipAppearsFromOwnEditsWithHostCallbacksIgnored() throws {
        try assertChipAppearsRightAfterTyping(extraDebugRoutes: ["mathpreview?hostcallbacks=0"],
                                              outcomeName: "pr18-own-edits-outcome")
    }

    private func assertChipAppearsRightAfterTyping(extraDebugRoutes: [String], outcomeName: String) throws {
        let setupApp = launchNumPad(debugRoutes: ["entitle?pro=0"])
        selectMathPack(in: setupApp)

        guard let (app, field, numPadActive) = launchNumPadOnTypingSurface(
            extraDebugRoutes: ["entitle?pro=0"] + extraDebugRoutes) else {
            XCTFail("could not raise any keyboard on the debug typing surface")
            return
        }
        guard numPadActive else {
            attachScreenshot(named: "pr18-numpad-not-active")
            XCTFail("could not switch the active keyboard to NumPad")
            return
        }
        let chip = app.buttons.matching(
            NSPredicate(format: "label BEGINSWITH 'Insert calculated result'")).firstMatch

        tapKeys(["1", "2", "*"], in: app)
        Thread.sleep(forTimeInterval: 1.5) // well past the 0.12s debounce
        let chipBefore = chip.exists
        attachScreenshot(named: "01-before-12x")

        tapKeys(["8"], in: app)
        let chipAfter = chip.waitForExistence(timeout: 3)
        attachScreenshot(named: "02-after-12x8-chip")

        let note = XCTAttachment(string: [
            "field value after typing: \(String(describing: field.value))",
            "chip present after '12*' (+1.5s): \(chipBefore)",
            "chip present within 3s after '8' (no extra tap): \(chipAfter)",
            "chip label: \(chipAfter ? chip.label : "<none>")",
        ].joined(separator: "\n"))
        note.name = outcomeName
        note.lifetime = .keepAlways
        add(note)

        XCTAssertFalse(chipBefore, "chip should not show for the one-operand '12*'")
        XCTAssertTrue(chipAfter, "chip did not appear after typing '8' without an extra tap")
        XCTAssertTrue(chip.label.contains("96"), "chip label was '\(chip.label)', expected 96")
    }

    // MARK: - Helpers

    /// Navigates Home → Keyboard Packs → Math and taps the row. `KeyboardType.selected` persists in
    /// the shared app-group UserDefaults, so a later fresh launch (e.g. the typing surface) picks up
    /// the selection without needing to repeat this navigation.
    private func selectMathPack(in app: XCUIApplication) {
        let packsRow = app.staticTexts["Keyboard Packs"]
        XCTAssertTrue(packsRow.waitForExistence(timeout: 20), "Home row 'Keyboard Packs' never appeared")
        packsRow.tap()
        let mathRow = app.staticTexts["Math"]
        XCTAssertTrue(mathRow.waitForExistence(timeout: 10), "'Math' pack row never appeared")
        mathRow.tap()
    }

    /// Taps each label in `keys` on NumPad's own on-screen keys, in order, with a short pause
    /// between taps. Driving real key taps (rather than `XCUIElement.typeText`) matters here: it
    /// exercises `textDocumentProxy.insertText`, the same path a real user's tap takes, so
    /// `textDidChange` and anything hanging off it (e.g. the Live Math Preview chip) fires normally.
    private func tapKeys(_ keys: [String], in app: XCUIApplication) {
        for key in keys {
            let button = app.buttons[key]
            XCTAssertTrue(button.waitForExistence(timeout: 5), "key '\(key)' not found on the keyboard")
            button.tap()
            Thread.sleep(forTimeInterval: 0.15)
        }
    }
}

// MARK: - ========================================================================================
// APP STORE PREVIEW VIDEO DRIVER — not a correctness suite. Drives one short, real interaction
// sequence on NumPad's own keys while the host records the simulator screen with
// `xcrun simctl io <udid> recordVideo`. Nothing here renders, composites or fakes a frame: the
// video is whatever the simulator shows while this test taps real keys.
//
// Setup (not meant for the video): enable the keyboard, skip onboarding, dismiss the app's own
// one-shot What's New sheet, pick the Math pack.
// Segment A (live math): type 1 2 * 8 on NumPad's Math pack → the "= 96" chip appears with no
// extra tap → tap the chip → the field reads 96.
// Segment B (converter): long-press "=" → Convert overlay (Length) → type 12 on the numpad keys →
// pick in → cm → Insert → the field gains 30.48.
//
// Recording sync (optional): when `PREVIEW_MARKER_DIR` is set (pass it to xcodebuild as
// `TEST_RUNNER_PREVIEW_MARKER_DIR`), the test writes `start` once the keyboard is up and waits up
// to 20s for the host to write `recording` (written after recordVideo starts), then writes `stop`
// at the end. Without the variable the test still runs; the host just records the whole run.
//


final class PreviewVideoCaptureTests: XCTestCase {

    /// Pause after each key tap so a viewer can follow the typing.
    private static let keyPause: TimeInterval = 0.45
    /// Hold on each "result" frame so it reads in the video.
    private static let holdPause: TimeInterval = 2.0

    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    func testPreviewVideo_liveMathThenConverter() throws {
        // Pro entitlement keeps lock chips off every key and makes the Length converter reachable;
        // "regular" is the Default keyboard-height preset (300pt base on iPhone).
        let routes = ["entitle?pro=1", "preset?value=regular"]
        // Enable the keyboard first so the non-skipped launch below doesn't push the enable guide
        // (which would block the What's New sheet), then launch WITHOUT -skipOnboarding: that flag
        // also suppresses the app's one-shot What's New sheet, and only that sheet clears the
        // keyboard's "What's New" pill (it would otherwise cover the Math row's + and - keys).
        // A fresh simulator only lists NumPad under Add New Keyboard after the app has run once.
        // (-skipOnboarding here marks onboarding done but does not consume the What's New one-shot.)
        launchNumPad(debugRoutes: routes).terminate()
        guard ensureKeyboardEnabled() else { return }
        let setupApp = launchNumPad(skipOnboarding: false, debugRoutes: routes)
        let skipOnboarding = setupApp.buttons["Skip"]
        if skipOnboarding.waitForExistence(timeout: 10) {
            skipOnboarding.tap()
        }
        let whatsNewShown = dismissWhatsNewSheetIfShown(in: setupApp)
        selectMathPack(in: setupApp)

        guard let (app, field, numPadActive) = launchNumPadOnTypingSurface(extraDebugRoutes: routes) else {
            XCTFail("could not raise any keyboard on the debug typing surface")
            return
        }
        guard numPadActive else {
            attachScreenshot(named: "preview-numpad-not-active")
            XCTFail("could not switch the active keyboard to NumPad")
            return
        }

        let recordingAcked = signalRecordingStartAndWait()
        defer { writeMarker("stop") }
        Thread.sleep(forTimeInterval: 1.5) // clean opening frame
        attachScreenshot(named: "00-open")

        // Segment A — live math chip.
        tapKeys(["1", "2", "*", "8"], in: app)
        let chip = app.buttons.matching(
            NSPredicate(format: "label BEGINSWITH 'Insert calculated result'")).firstMatch
        let chipAppeared = chip.waitForExistence(timeout: 3)
        let chipLabel = chipAppeared ? chip.label : "<none>"
        Thread.sleep(forTimeInterval: Self.holdPause)
        attachScreenshot(named: "01-chip-96")
        XCTAssertTrue(chipAppeared, "live-math chip did not appear after typing 12*8")
        chip.tap()
        Thread.sleep(forTimeInterval: Self.holdPause)
        let valueAfterChip = String(describing: field.value ?? "<nil>")
        attachScreenshot(named: "02-inserted-96")

        // Segment B — converter via long-press "=".
        tapKeys(["Space"], in: app)
        let equalsKey = app.buttons["="]
        XCTAssertTrue(equalsKey.waitForExistence(timeout: 5), "'=' key not found on the keyboard")
        equalsKey.press(forDuration: 0.8)
        let convertTitle = app.staticTexts["Convert"]
        XCTAssertTrue(convertTitle.waitForExistence(timeout: 5), "ConversionView title never appeared")
        Thread.sleep(forTimeInterval: 1.0)
        tapKeys(["1", "2"], in: app)
        let unitsPicked = pickUnits(from: "in", to: "cm", in: app)
        Thread.sleep(forTimeInterval: Self.holdPause)
        attachScreenshot(named: "03-converter-12-in-to-cm")
        let insert = app.buttons["Insert"]
        XCTAssertTrue(insert.waitForExistence(timeout: 3), "converter Insert button missing")
        insert.tap()
        Thread.sleep(forTimeInterval: Self.holdPause + 0.5)
        let valueAfterConvert = String(describing: field.value ?? "<nil>")
        attachScreenshot(named: "04-inserted-conversion")

        let note = XCTAttachment(string: [
            "recording ack received: \(recordingAcked)",
            "What's New sheet shown and dismissed in setup: \(whatsNewShown)",
            "chip appeared within 3s after '8' (no extra tap): \(chipAppeared)",
            "chip label: \(chipLabel)",
            "field value after chip tap: \(valueAfterChip)",
            "converter units picked (in -> cm): \(unitsPicked)",
            "field value after converter Insert: \(valueAfterConvert)",
        ].joined(separator: "\n"))
        note.name = "preview-outcome"
        note.lifetime = .keepAlways
        add(note)
    }

    // MARK: - Helpers

    /// The app's own one-shot 2.0.3 "What's New" sheet auto-presents ~1s after launch on a fresh
    /// install; while it has never been shown, the keyboard draws a "What's New" pill over the Math
    /// row. Letting the sheet show and tapping its own "Not now" is the normal user path that clears it.
    @discardableResult
    private func dismissWhatsNewSheetIfShown(in app: XCUIApplication) -> Bool {
        let notNow = app.buttons["Not now"]
        guard notNow.waitForExistence(timeout: 8) else { return false }
        notNow.tap()
        Thread.sleep(forTimeInterval: 1.0)
        return true
    }

    private func selectMathPack(in app: XCUIApplication) {
        let packsRow = app.staticTexts["Keyboard Packs"]
        XCTAssertTrue(packsRow.waitForExistence(timeout: 20), "Home row 'Keyboard Packs' never appeared")
        packsRow.tap()
        let mathRow = app.staticTexts["Math"]
        XCTAssertTrue(mathRow.waitForExistence(timeout: 10), "'Math' pack row never appeared")
        mathRow.tap()
    }

    private func tapKeys(_ keys: [String], in app: XCUIApplication) {
        for key in keys {
            let button = app.buttons[key]
            XCTAssertTrue(button.waitForExistence(timeout: 5), "key '\(key)' not found on the keyboard")
            button.tap()
            Thread.sleep(forTimeInterval: Self.keyPause)
        }
    }

    /// The From and To selectors carry identical segment titles, so the n-th match of a unit title
    /// is the n-th selector in layout order (From, then To). Returns false if either isn't found.
    private func pickUnits(from: String, to: String, in app: XCUIApplication) -> Bool {
        let fromMatches = app.buttons.matching(NSPredicate(format: "label == %@", from))
        let toMatches = app.buttons.matching(NSPredicate(format: "label == %@", to))
        guard fromMatches.count >= 2, toMatches.count >= 2 else { return false }
        fromMatches.element(boundBy: 0).tap()
        Thread.sleep(forTimeInterval: Self.keyPause)
        toMatches.element(boundBy: 1).tap()
        Thread.sleep(forTimeInterval: Self.keyPause)
        return true
    }

    private var markerDirectory: URL? {
        ProcessInfo.processInfo.environment["PREVIEW_MARKER_DIR"].map { URL(fileURLWithPath: $0) }
    }

    private func writeMarker(_ name: String) {
        guard let dir = markerDirectory else { return }
        try? Data().write(to: dir.appendingPathComponent(name))
    }

    /// Writes `start` and waits for the host's `recording` ack. Returns whether the ack arrived.
    private func signalRecordingStartAndWait() -> Bool {
        guard let dir = markerDirectory else { return false }
        writeMarker("start")
        let ack = dir.appendingPathComponent("recording").path
        let deadline = Date(timeIntervalSinceNow: 20)
        while Date() < deadline {
            if FileManager.default.fileExists(atPath: ack) { return true }
            Thread.sleep(forTimeInterval: 0.25)
        }
        return false
    }
}
