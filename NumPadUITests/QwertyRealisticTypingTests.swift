//
//  QwertyRealisticTypingTests.swift
//  NumPadUITests
//
//  Realistic-typing E2E scenarios for the QWERTY (NumPad Type) page — the automated half of
//  docs/plans/full-keyboard/2026-07-21-typing-test-protocol.md. Each test types a real
//  sentence key-by-key through the extension process and asserts the FINAL text, so the whole
//  pipeline (shift machine, autocap, boundary autocorrect, suggestion chips, revert) is
//  exercised the way a user exercises it. Two of these are regression nets for live device
//  bugs fixed on this branch:
//    - 1e60372b: QwertyKeyboardView.hitTest stole suggestion-bar touches (chip taps dead) —
//      see testSuggestionChipTapInsertsCandidate.
//    - 386b010b: autocap engaged on transiently-empty proxy context after replaceCurrentWord
//      bursts (phantom mid-sentence capitals) — see
//      testAutocorrectRepairsCheckerHeadAndSuggestsVariantRepair and
//      testFastTypingBurstNoPhantomCapitals.
//
//  Setup/navigation helpers are adapted from QwertyTypeSmokeTests (which first solved keyboard
//  enablement via Settings.app, either-page detection, and stable-label anchoring). Letter keys
//  are NEVER anchored by a fixed-case label — autocap relabels the whole grid — so typing taps
//  whichever case of a letter currently exists and the assertions judge the OUTPUT.
//
//  DETERMINISM / cross-run contamination: every test launch applies the DEBUG-only
//  `qwertytestreset` route before entitlement, rollout, and typing-surface routes. That clears
//  persisted dictionary/touch personalization, bumps the stale-write generation, and pins the
//  QWERTY behavior settings these assertions require.
//

import XCTest

final class QwertyRealisticTypingTests: XCTestCase {

    /// Settings.app enablement survives across tests in one runner process — drive it once and
    /// skip the (slow, flake-prone) Settings navigation for every later test in the run.
    private static var keyboardEnsuredThisProcess = false

    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    // MARK: - Page detection + raising (adapted from QwertyTypeSmokeTests)

    /// QWERTY page frontmost: its two unique utility keys carry stable accessibility labels.
    /// Letter keys can't anchor this (autocap relabels "q"/"Q"), and the number row can't
    /// either (a pack row may occupy the strip).
    private func isQwertyPageActive(_ app: XCUIApplication) -> Bool {
        app.buttons["Switch pack"].firstMatch.exists && app.buttons["NumPad"].firstMatch.exists
    }

    /// NumPad keyboard (either page) frontmost — both pages carry the "Switch pack" key; no
    /// system keyboard has one.
    private func isNumPadKeyboardRaised(_ app: XCUIApplication) -> Bool {
        app.buttons["Switch pack"].firstMatch.exists
    }

    /// Makes the NumPad keyboard active via the system globe's long-press picker (tap-cycle
    /// fallback). `includeAppButtons` stays false: the QWERTY page's own page-switch key is a
    /// button labeled exactly "NumPad" and must never be mistaken for a picker row.
    @discardableResult
    private func activateNumPadKeyboard(_ app: XCUIApplication) -> Bool {
        switchToKeyboard(app, named: "NumPad", includeAppButtons: false,
                         isActive: { self.isNumPadKeyboardRaised($0) })
    }

    /// Brings the QWERTY page frontmost. Unlike the smoke's goToQwertyPage, this does NOT force
    /// a numpad-page round trip when the keyboard restored straight onto QWERTY (last-used page
    /// persistence): these tests exercise typing, not the strip's numpad-context semantics, so
    /// the fast path is both sufficient and faster.
    @discardableResult
    private func ensureQwertyPage(_ app: XCUIApplication) -> Bool {
        if isQwertyPageActive(app) { return true }
        let letters = app.buttons["Letters"].firstMatch
        guard letters.waitForExistence(timeout: 5) else { return false }
        letters.tap()
        Thread.sleep(forTimeInterval: 0.8)
        return isQwertyPageActive(app)
    }

    /// Generic keyboard switch via the system globe's long-press picker (verbatim from
    /// QwertyTypeSmokeTests — see there for the picker-row label taxonomy on this runtime).
    @discardableResult
    private func switchToKeyboard(_ app: XCUIApplication, named name: String,
                                  includeAppButtons: Bool,
                                  isActive: (XCUIApplication) -> Bool) -> Bool {
        if isActive(app) { return true }
        let tutorialContinue = app.buttons["Continue"]
        if tutorialContinue.waitForExistence(timeout: 2) {
            tutorialContinue.tap()
        }
        let springboard = XCUIApplication(bundleIdentifier: "com.apple.springboard")
        for _ in 0..<4 {
            let globe = app.buttons["Next keyboard"].firstMatch
            guard globe.waitForExistence(timeout: 4) else { break }
            globe.press(forDuration: 1.2)
            let pickerRow = NSPredicate(
                format: "label == %@ OR label BEGINSWITH %@ OR label BEGINSWITH %@",
                name, name + " \u{2014}", name + ",")
            var candidates = [app.cells.matching(pickerRow).firstMatch,
                              springboard.cells.matching(pickerRow).firstMatch,
                              springboard.staticTexts[name].firstMatch,
                              springboard.buttons[name].firstMatch]
            if includeAppButtons {
                candidates.append(app.staticTexts[name].firstMatch)
                candidates.append(app.buttons[name].firstMatch)
            }
            if let menuItem = candidates.first(where: { $0.waitForExistence(timeout: 2) }) {
                menuItem.tap()
            } else {
                // No picker appeared — treat the press as a plain tap-cycle step.
                globe.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()
            }
            Thread.sleep(forTimeInterval: 1.5)
            if tutorialContinue.exists { tutorialContinue.tap() }
            if isActive(app) { return true }
        }
        return isActive(app)
    }

    /// Shared per-test entry: keyboard enabled (Settings driven at most once per process),
    /// app launched onto the debug typing surface with Pro + rollout flags, NumPad keyboard
    /// active, QWERTY page frontmost. Returns nil after its own XCTFail describing the step
    /// that didn't resolve.
    private func raiseQwertyTypingSurface() -> (app: XCUIApplication, field: XCUIElement)? {
        if !Self.keyboardEnsuredThisProcess {
            guard ensureKeyboardEnabled() else { return nil }
            Self.keyboardEnsuredThisProcess = true
        }
        let app = launchNumPad(debugRoutes: [
            "qwertytestreset",
            "entitle?pro=1",
            "fullkeyboard?enabled=1",
            "typing"
        ])
        let field = app.textFields.firstMatch
        guard field.waitForExistence(timeout: 20) else {
            XCTFail("typing surface never appeared")
            return nil
        }
        if !waitForAnyKeyboard(app, timeout: 6) {
            field.tap()
            guard waitForAnyKeyboard(app, timeout: 10) else {
                XCTFail("no keyboard ever appeared on the typing surface")
                return nil
            }
        }
        guard activateNumPadKeyboard(app) else {
            attachScreenshot(named: "keyboard-switch-failed")
            XCTFail("could not make the NumPad keyboard active")
            return nil
        }
        guard ensureQwertyPage(app) else {
            attachScreenshot(named: "qwerty-page-failed")
            XCTFail("could not reach the QWERTY page")
            return nil
        }
        return (app, field)
    }

    // MARK: - Typing

    /// Types `text` key-by-key on the QWERTY page. Spaces tap the "space" bar; every other
    /// character is looked up by EITHER case of its label (autocap/shift relabel the whole
    /// letter grid, and exactly one casing of each letter key exists at any moment — for
    /// case-invariant keys like "." both queries are the same). The tap inserts whatever case
    /// the shift machine dictates, so autocap itself stays under test: callers assert the
    /// final text, never the tap sequence. No artificial delays — XCUITest's own pacing is
    /// the "fast typing" the burst test wants.
    private func typeOnQwerty(_ app: XCUIApplication, _ text: String) {
        for character in text {
            if character == " " {
                app.buttons["space"].firstMatch.tap()
                continue
            }
            tapKeyEitherCase(app, String(character))
        }
    }

    private func tapKeyEitherCase(_ app: XCUIApplication, _ character: String) {
        for _ in 0..<3 {
            let lower = app.buttons[character.lowercased()].firstMatch
            if lower.exists {
                lower.tap()
                return
            }
            let upper = app.buttons[character.uppercased()].firstMatch
            if upper.exists {
                upper.tap()
                return
            }
            Thread.sleep(forTimeInterval: 0.3)  // grid mid-relabel — retry with a fresh query
        }
        XCTFail("no key labeled '\(character)' in either case on the current layer")
    }

    /// Final-text read: one settle beat so the last extension-side edit lands in the field's
    /// accessibility value before judging it.
    private func settledText(of field: XCUIElement) -> String {
        Thread.sleep(forTimeInterval: 0.8)
        return (field.value as? String) ?? ""
    }

    // MARK: - 1. Clean sentence (phantom-capitals regression net, no-correction path)

    func testCleanSentenceTypesVerbatim() throws {
        guard let (app, field) = raiseQwertyTypingSurface() else { return }
        // Every word is correctly spelled — no boundary may rewrite anything. The trailing
        // space pushes the last word through its boundary pass too.
        typeOnQwerty(app, "the quick brown fox jumps over the lazy dog ")
        let text = settledText(of: field)
        attachScreenshot(named: "clean-sentence")
        // Full equality: exactly one capital (the autocap'd sentence start) and nothing else
        // changed. Any phantom mid-sentence capital or spurious "correction" fails here.
        XCTAssertEqual(text, "The quick brown fox jumps over the lazy dog ",
                       "clean sentence must land verbatim with only the autocap'd first letter")
    }

    // MARK: - 2. Boundary autocorrect + conservative variant suggestion

    func testAutocorrectRepairsCheckerHeadAndSuggestsVariantRepair() throws {
        guard let (app, field) = raiseQwertyTypingSurface() else { return }
        // The system checker ranks "hello" first for "helllo", so the one-edit confidence gate
        // auto-applies it. "accommodate" is instead supplied by our checker-validated typo-variant
        // path on this runtime; because it is not the system checker's first guess, the conservative
        // precision policy must suggest it without silently rewriting the user's text.
        typeOnQwerty(app, "helllo there. i need to accomodate")
        let variantSuggestion = app.buttons.matching(
            NSPredicate(format: "label ==[c] 'accommodate'")).firstMatch
        XCTAssertTrue(
            variantSuggestion.waitForExistence(timeout: 5),
            "checker-validated doubled-letter repair must remain available as a suggestion"
        )
        typeOnQwerty(app, " them ")
        let text = settledText(of: field)
        attachScreenshot(named: "doubled-letter-confidence-policy")
        XCTAssertEqual(
            text,
            "Hello there. I need to accomodate them ",
            "checker-head correction must land, conservative variant must stay literal, and continuation must stay lowercase"
        )
    }

    // MARK: - 3. Suggestion chip tap inserts the candidate (hitTest regression net)

    func testSuggestionChipTapInsertsCandidate() throws {
        guard let (app, field) = raiseQwertyTypingSurface() else { return }
        typeOnQwerty(app, "teh")
        // The bar shows [literal “Teh” | candidates…] with "The" ranked first (the same
        // pipeline the smoke's autocorrect assert proves). Match the candidate chip
        // case-insensitively: the chip shows the checker's RAW guess (only decide() runs
        // matchCase), and guess casing is an OS-vocabulary detail, not ours to pin.
        let candidateChip = app.buttons.matching(
            NSPredicate(format: "label ==[c] 'the'")).firstMatch
        guard candidateChip.waitForExistence(timeout: 5) else {
            attachScreenshot(named: "chip-missing")
            return XCTFail("suggestion bar never offered a 'the' candidate chip for 'teh'")
        }
        // Regression net for 1e60372b: tap the chip near its BOTTOM edge (~6.6pt above the
        // key grid on the 44pt bar — outside the keyboard's 4pt hitTest slop). Before the fix
        // the keyboard's zero-dead-zone routing claimed every bar touch and a top-row letter
        // was inserted instead; this tap is the closest simulator reproduction of the dead
        // device chips.
        candidateChip.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.85)).tap()
        let text = settledText(of: field)
        attachScreenshot(named: "chip-candidate-tapped")
        // Case-insensitive on the SAME OS-casing grounds as the chip query; the length pins
        // everything else: replacement happened ("teh" gone), the chip's trailing space
        // landed, and — critically — no top-row letter was inserted (the pre-fix failure
        // left "Teh" + a stolen letter, which can never lowercase to "the ").
        XCTAssertEqual(text.lowercased(), "the ",
                       "chip tap must replace the word and append a space — never a top-row letter")
    }

    // MARK: - 4. Literal chip keeps the typed word (and blocks re-correction)

    func testChipLiteralKeepsTypedWord() throws {
        guard let (app, field) = raiseQwertyTypingSurface() else { return }
        // A dedicated typo keeps this test's in-session acceptance behavior isolated from the
        // correction examples used by the other scenarios. The next test launch resets it.
        typeOnQwerty(app, "fone")
        // The literal slot is always first and shows the typed word in curly quotes.
        let literalChip = app.buttons["\u{201C}Fone\u{201D}"].firstMatch
        guard literalChip.waitForExistence(timeout: 5) else {
            attachScreenshot(named: "literal-chip-missing")
            return XCTFail("suggestion bar never offered the literal \u{201C}Fone\u{201D} chip")
        }
        literalChip.tap()
        // The literal tap accepts the word as typed (inserting the trailing space itself) and
        // registers a session-wide rejection — typing the same word again must survive its
        // boundary uncorrected.
        typeOnQwerty(app, "fone ")
        let text = settledText(of: field)
        attachScreenshot(named: "literal-chip-kept")
        XCTAssertEqual(text, "Fone fone ",
                       "literal chip must keep the typed form and block re-correction at later boundaries")
    }

    // MARK: - 5. Sentence punctuation autocap

    func testSentencePunctuationAutocap() throws {
        guard let (app, field) = raiseQwertyTypingSurface() else { return }
        // "." lives on the letters layer (period/comma flank space by default). The word after
        // ". " must get its capital ("And"); every mid-sentence word must not.
        typeOnQwerty(app, "this is one. and this is two.")
        let text = settledText(of: field)
        attachScreenshot(named: "sentence-autocap")
        XCTAssertEqual(text, "This is one. And this is two.",
                       "autocap must fire at the sentence start and after '. ' — nowhere else")
    }

    // MARK: - 6. Backspace reverts the last autocorrect

    func testBackspaceRevertsAutocorrect() throws {
        guard let (app, field) = raiseQwertyTypingSurface() else { return }
        typeOnQwerty(app, "teh ")
        // Precondition: the boundary correction fired (same assert as the smoke) — without it
        // there is nothing to revert and the failure should point here, not at the revert.
        XCTAssertEqual(settledText(of: field), "The ",
                       "boundary autocorrect must fire before the revert can be tested")
        XCTAssertTrue(app.buttons["Corrected to The"].firstMatch.waitForExistence(timeout: 3),
                      "the stable bar must expose the corrected marker")
        XCTAssertTrue(app.buttons["Undo \u{201C}Teh\u{201D}"].firstMatch.exists,
                      "the corrected state must expose the literal undo chip")
        // ACTUAL revert mechanics (QwertyAutocorrectHistory.consumeRevert +
        // QwertyPageHost.handleBackspace, pinned here): ONE backspace immediately after the
        // correction consumes the boundary character AND the corrected word, restoring the
        // typed original WITHOUT a trailing space — "The " becomes "Teh", not "Teh ". The
        // reverted word is also remembered (session reject list) so it won't re-correct.
        app.buttons["Delete"].firstMatch.tap()
        let text = settledText(of: field)
        attachScreenshot(named: "revert-after-backspace")
        XCTAssertEqual(text, "Teh",
                       "one backspace after the correction must restore the typed original (no trailing space)")
        // End here because a later boundary would test personal-dictionary learning, not revert.
    }

    func testLiteralUndoChipRevertsAutocorrect() throws {
        guard let (app, field) = raiseQwertyTypingSurface() else { return }
        typeOnQwerty(app, "teh ")
        XCTAssertEqual(settledText(of: field), "The ",
                       "boundary autocorrect must fire before literal undo")

        let undo = app.buttons["Undo \u{201C}Teh\u{201D}"].firstMatch
        guard undo.waitForExistence(timeout: 3) else {
            attachScreenshot(named: "literal-undo-missing")
            return XCTFail("corrected state never exposed the literal undo chip")
        }
        undo.tap()

        let text = settledText(of: field)
        attachScreenshot(named: "literal-undo-applied")
        XCTAssertEqual(text, "Teh",
                       "literal undo must share the immediate correction-revert path")
        XCTAssertFalse(app.buttons["Corrected to The"].firstMatch.exists,
                       "the corrected state must clear after literal undo")
    }

    func testPageSwitchInvalidatesImmediateCorrectionRevert() throws {
        guard let (app, field) = raiseQwertyTypingSurface() else { return }
        typeOnQwerty(app, "teh ")
        XCTAssertEqual(settledText(of: field), "The ",
                       "boundary autocorrect must fire before the page-switch regression")

        app.buttons["NumPad"].firstMatch.tap()
        let letters = app.buttons["Letters"].firstMatch
        guard letters.waitForExistence(timeout: 5) else {
            attachScreenshot(named: "stale-revert-numpad-missing")
            return XCTFail("NumPad page did not appear after leaving QWERTY")
        }
        letters.tap()
        guard app.buttons["Delete"].firstMatch.waitForExistence(timeout: 5) else {
            attachScreenshot(named: "stale-revert-qwerty-missing")
            return XCTFail("QWERTY page did not return after the page switch")
        }

        app.buttons["Delete"].firstMatch.tap()
        XCTAssertEqual(settledText(of: field), "The",
                       "Backspace after a page round-trip must delete normally, not restore Teh")
    }

    // MARK: - 7. Fast continuous burst — no phantom capitals

    func testFastTypingBurstNoPhantomCapitals() throws {
        guard let (app, field) = raiseQwertyTypingSurface() else { return }
        // 20 words typed continuously with no delays beyond XCUITest's own pacing — the
        // closest simulator approximation of the owner's real-world fast-typing report that
        // surfaced the phantom-capitals bug. Every word is correctly spelled so the expected
        // output is fully deterministic.
        let burst = "no word after the first one should ever get a stray capital letter while we type this long test line "
        typeOnQwerty(app, burst)
        let text = settledText(of: field)
        attachScreenshot(named: "fast-burst")
        // Targeted assert first so a phantom-capital failure names the regression directly.
        let strayCapitals = text.dropFirst().filter { $0.isUppercase }
        XCTAssertEqual(String(strayCapitals), "",
                       "phantom capitals appeared mid-burst: \(text)")
        XCTAssertEqual(text, "No word after the first one should ever get a stray capital letter while we type this long test line ",
                       "burst paragraph must land verbatim with only the leading autocap")
    }

    // MARK: - 8. Space tap/swipe/cursor interaction

    func testSpaceTapQuickSwipeAndHoldCursorInteraction() throws {
        guard let (app, field) = raiseQwertyTypingSurface() else { return }
        typeOnQwerty(app, "abc")

        let space = app.buttons["space"].firstMatch
        XCTAssertTrue(space.waitForExistence(timeout: 3))
        space.tap()

        // A sub-threshold swipe still means Space. Keep both coordinates inside the key so
        // this specifically tests gesture arbitration rather than UIControl hit slop.
        let quickStart = space.coordinate(withNormalizedOffset: CGVector(dx: 0.35, dy: 0.5))
        let quickEnd = space.coordinate(withNormalizedOffset: CGVector(dx: 0.65, dy: 0.5))
        quickStart.press(forDuration: 0.1, thenDragTo: quickEnd)
        XCTAssertEqual(settledText(of: field), "Abc  ",
                       "tap and quick swipe must each insert exactly one Space")

        // End this sub-threshold swipe beyond the key's right edge. It must travel through
        // `.touchUpOutside` while the long-press recognizer fails, and still insert once.
        let outsideStart = space.coordinate(withNormalizedOffset: CGVector(dx: 0.65, dy: 0.5))
        let outsideEnd = space.coordinate(withNormalizedOffset: CGVector(dx: 1.15, dy: 0.5))
        outsideStart.press(forDuration: 0.1, thenDragTo: outsideEnd)
        XCTAssertEqual(settledText(of: field), "Abc   ",
                       "a quick swipe ending outside Space must insert exactly once")

        typeOnQwerty(app, "de")
        let beforeCursorMove = settledText(of: field)
        let cursorStart = space.coordinate(withNormalizedOffset: CGVector(dx: 0.65, dy: 0.5))
        let cursorEnd = space.coordinate(withNormalizedOffset: CGVector(dx: 0.25, dy: 0.5))
        cursorStart.press(forDuration: 0.5, thenDragTo: cursorEnd)
        typeOnQwerty(app, "x")

        let text = settledText(of: field)
        attachScreenshot(named: "space-hold-cursor")
        XCTAssertEqual(text.count, beforeCursorMove.count + 1,
                       "cursor mode must not insert a Space when the hold ends")
        XCTAssertNotEqual(text, beforeCursorMove + "x",
                          "hold-then-drag must move the caret before the next insertion")
    }

    // MARK: - 9. Alternate callout release

    func testAlternateCalloutInsertsUppercaseSelectionOnRelease() throws {
        guard let (app, field) = raiseQwertyTypingSurface() else { return }
        let eKey = app.buttons["E"].firstMatch
        XCTAssertTrue(eKey.waitForExistence(timeout: 3))

        eKey.press(forDuration: 0.6)

        let text = settledText(of: field)
        attachScreenshot(named: "alternate-release")
        let uppercaseAlternates = Set(["È", "É", "Ê", "Ë", "Ē", "Ė", "Ę"])
        XCTAssertTrue(uppercaseAlternates.contains(text),
                      "release from the E callout must insert the highlighted uppercase alternate")
        XCTAssertEqual(app.sheets.count, 0,
                       "alternates must be an attached key callout, never an action sheet")
    }
    // MARK: - Touch-mechanics helpers (tracker slides need app-anchored coordinates)

    /// The current element for a letter key in EITHER case (autocap relabels the grid — same
    /// rule as tapKeyEitherCase). Returns nil, without failing, when neither casing exists.
    private func letterKey(_ app: XCUIApplication, _ character: String) -> XCUIElement? {
        let lower = app.buttons[character.lowercased()].firstMatch
        if lower.exists { return lower }
        let upper = app.buttons[character.uppercased()].firstMatch
        if upper.exists { return upper }
        return nil
    }

    /// App-anchored coordinate at the center of `frame`, captured BEFORE a gesture starts.
    /// Element-anchored coordinates re-resolve their element while a gesture runs; a
    /// down-activated layer switch rebuilds the whole grid mid-slide (and a commit relabels
    /// it), so slide gestures pin their points in stable app space instead.
    private func appCoordinate(_ app: XCUIApplication, atCenterOf frame: CGRect) -> XCUICoordinate {
        let appFrame = app.frame
        return app.coordinate(withNormalizedOffset: CGVector(
            dx: (frame.midX - appFrame.minX) / appFrame.width,
            dy: (frame.midY - appFrame.minY) / appFrame.height))
    }

    // MARK: - 10. Slide-to-retarget (tracker: the RELEASED key commits, never the origin)

    func testSlideToRetargetCommitsReleasedKeyNotOrigin() throws {
        guard let (app, field) = raiseQwertyTypingSurface() else { return }
        // t → r deliberately: NEITHER key has alternates (QwertyAlternates map), so even if
        // the synthesized hold brushed the 0.4s dwell no callout could claim the touch — and
        // the 0.1s hold stays well under the threshold anyway.
        guard let tKey = letterKey(app, "t"), let rKey = letterKey(app, "r") else {
            return XCTFail("t/r keys not found on the letters layer")
        }
        let start = appCoordinate(app, atCenterOf: tKey.frame)
        let end = appCoordinate(app, atCenterOf: rKey.frame)
        start.press(forDuration: 0.1, thenDragTo: end)

        let text = settledText(of: field)
        attachScreenshot(named: "slide-retarget")
        // Case-insensitive by the suite's letter-key rule: the slide's shift interplay is the
        // tracker/shift-machine contract (unit-tested in QwertyTouchTrackerTests); THIS test
        // pins WHICH key committed. Exactly one character, and it is r — a "t" here means the
        // origin committed (the pre-tracker UIControl behavior), "tr" means both did.
        XCTAssertEqual(text.lowercased(), "r",
                       "slide must commit the RELEASED key (r), never the origin (t): got '\(text)'")
    }

    // MARK: - 11. Layer-slide (down on 123, slide to a digit, release types it + restores letters)

    func testLayerSlideFrom123ToDigitTypesDigitAndRestoresLetters() throws {
        guard let (app, field) = raiseQwertyTypingSurface() else { return }
        // The symbols layer's digit row shares the letters top row's exact 10-key geometry
        // (QwertyLayout.symbolRows top vs lettersRows row 1), so "5" will appear precisely
        // where "t" is now. Capture that point BEFORE the down-activated "123" rebuilds the
        // grid — the digit's element does not exist yet when the gesture must begin.
        guard let tKey = letterKey(app, "t") else {
            return XCTFail("t key not found to derive the digit-5 position")
        }
        let digitPoint = appCoordinate(app, atCenterOf: tKey.frame)
        let layerKey = app.buttons["123"].firstMatch
        guard layerKey.waitForExistence(timeout: 3) else {
            return XCTFail("123 layer key not found on the letters layer")
        }
        let layerPoint = appCoordinate(app, atCenterOf: layerKey.frame)
        // Touch-down on 123 switches the layer immediately (down-activated); the SAME
        // continuous touch slides to the digit and the release commits it via the tracker's
        // modifier-slide path, which also restores the pre-slide layer.
        layerPoint.press(forDuration: 0.1, thenDragTo: digitPoint)

        let text = settledText(of: field)
        attachScreenshot(named: "layer-slide-digit")
        XCTAssertEqual(text, "5",
                       "releasing a 123-slide on a digit must type that digit: got '\(text)'")
        // Letters must restore WITHOUT any further tap: the "123" key exists only on the
        // letters layer (the symbol layers carry ABC / #+= instead), and a letter key in
        // either case seals it.
        XCTAssertTrue(app.buttons["123"].firstMatch.waitForExistence(timeout: 3),
                      "letters layer must restore automatically after the layer-slide commit")
        XCTAssertNotNil(letterKey(app, "q"),
                        "letter keys must be back after the layer-slide commit")
    }

    // MARK: - 12. Fast alternating burst (rollover's per-touch bookkeeping under speed)

    // TRUE concurrent multitouch rollover is NOT synthesizable through public XCUITest API:
    // XCUICoordinate has no multi-finger press, and the multi-finger XCUIElement gestures
    // (twoFingerTap / pinch / rotate) neither place two fingers on arbitrary per-finger
    // coordinates nor stagger their lifts — and staggered overlapping lifts on distinct keys
    // ARE rollover. Concurrent semantics (each touch commits on its own up, in up order; a
    // second down never disturbs the first) are pinned by the pure state-machine suite,
    // NumPadTests/QwertyTouchTrackerTests (testRolloverInterleavedCommitsInUpOrder,
    // testRolloverNestedCommitsInUpOrder, testSecondTouchDownDoesNotDisturbTheFirst), and
    // exercised for real by the device protocol's two-thumb burst step (Part B). This test
    // covers the E2E slice XCUITest CAN drive: a maximum-speed alternating burst whose
    // per-touch tracker bookkeeping (highlight → commit → release per touch id) must never
    // drop or double a character.
    func testFastAlternatingKeysBurstNoDroppedOrDuplicatedCharacters() throws {
        guard let (app, field) = raiseQwertyTypingSurface() else { return }
        guard let tKey = letterKey(app, "t"), let rKey = letterKey(app, "r") else {
            return XCTFail("t/r keys not found on the letters layer")
        }
        // Coordinate taps: key FRAMES are stable across autocap relabels (only labels
        // change), so two pre-captured app-anchored points let the burst run with zero
        // re-query pauses — strictly faster than typeOnQwerty's per-character label lookups.
        let tPoint = appCoordinate(app, atCenterOf: tKey.frame)
        let rPoint = appCoordinate(app, atCenterOf: rKey.frame)
        for _ in 0..<6 {
            tPoint.tap()
            rPoint.tap()
        }
        let text = settledText(of: field)
        attachScreenshot(named: "alternating-burst")
        // Count first so a drop/double failure names itself before the exact-string diff.
        XCTAssertEqual(text.count, 12,
                       "12 taps must land exactly 12 characters — dropped/duplicated: '\(text)'")
        // No space was typed, so no boundary pass may rewrite anything; only the leading
        // autocap capitalizes.
        XCTAssertEqual(text, "Trtrtrtrtrtr",
                       "alternating burst must land verbatim: got '\(text)'")
    }
}
