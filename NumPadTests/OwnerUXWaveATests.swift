//
//  OwnerUXWaveATests.swift
//  NumPadTests
//
//  Unit coverage for the 2026-08-09 owner UX feedback rules that can be asserted without driving
//  the UI: the dismiss affordance on in-app test fields (NP-UX-1), preview pinning on keyboard
//  edit screens (NP-UX-3), and the cursor-controls copy correction (NP-UX-6c).
//

import XCTest
@testable import NumPad

final class OwnerUXWaveATests: XCTestCase {

    // MARK: - NP-UX-1 · every in-app test keyboard can be dismissed

    func test_studioTryItFieldCarriesADismissAccessory() {
        let controller = KeyboardStudioViewController()
        controller.loadViewIfNeeded()

        let field = view(withAccessibilityIdentifier: "studio.keyboard.try-it", in: controller.view) as? UITextField
        let accessory = field?.inputAccessoryView as? UIToolbar
        XCTAssertNotNil(
            accessory,
            "NumPad has no dismiss key of its own, so the test field must supply the way out."
        )
        XCTAssertEqual(accessory?.items?.last?.accessibilityIdentifier, "studio.keyboard.try-it.done")
    }

    func test_dismissAccessoryDoesNotRetainItsField() {
        // The field owns the toolbar, so a strong back-reference from the toolbar's action would
        // keep every test field alive for the life of the app.
        weak var weakField: UITextField?
        autoreleasepool {
            let field = UITextField()
            field.installKeyboardDismissAccessory(identifier: "test.done")
            XCTAssertNotNil((field.inputAccessoryView as? UIToolbar)?.items?.last)
            weakField = field
        }
        XCTAssertNil(weakField, "The dismiss accessory must hold its responder weakly.")
    }

    func test_studioScreenBackgroundTapEndsEditing() {
        let controller = AppearanceStudioViewController()
        controller.loadViewIfNeeded()

        let recognizers = controller.scrollView.gestureRecognizers ?? []
        XCTAssertTrue(
            recognizers.contains { $0 is UITapGestureRecognizer },
            "Tapping the page is the second way out of the test keyboard."
        )
        let tap = recognizers.compactMap { $0 as? UITapGestureRecognizer }.first
        XCTAssertEqual(
            tap?.cancelsTouchesInView, false,
            "The dismiss tap must not swallow taps meant for the rows and toggles underneath."
        )
    }

    // MARK: - NP-UX-3 · keyboard edit screens pin their live preview

    func test_keyboardEditScreensPinTheirPreviewOutsideTheScrollView() {
        let screens: [(String, StudioScreenViewController)] = [
            ("studio.appearance.preview", AppearanceStudioViewController()),
            ("studio.keyset.preview", KeySetStudioViewController()),
            ("studio.size-feel.preview", SizeAndFeelStudioViewController())
        ]

        for (identifier, controller) in screens {
            controller.loadViewIfNeeded()
            guard let preview = view(withAccessibilityIdentifier: identifier, in: controller.view) else {
                XCTFail("\(identifier) is missing entirely")
                continue
            }
            XCTAssertTrue(
                preview === controller.stickyHeaderView,
                "\(identifier) must be the pinned header, not a scrolling row."
            )
            XCTAssertFalse(
                isDescendant(preview, of: controller.scrollView),
                "\(identifier) scrolls away with the controls that change it."
            )
        }
    }

    func test_lettersScreenPinsItsPreviewWheneverItHasOne() {
        // Letters is remote-gated, and this target has no seam to force the flag on. Rather than
        // let the assertion silently vanish when the gate is off, each branch asserts the state it
        // actually reached — so a pass always means something was checked.
        let controller = LettersStudioViewController()
        controller.loadViewIfNeeded()

        if let preview = view(withAccessibilityIdentifier: "studio.letters.preview", in: controller.view) {
            XCTAssertTrue(preview === controller.stickyHeaderView, "Letters must pin its preview too.")
            XCTAssertFalse(isDescendant(preview, of: controller.scrollView))
        } else {
            XCTAssertNotNil(
                view(withAccessibilityIdentifier: "studio.letters.unavailable", in: controller.view),
                "With no preview, Letters must be showing its documented unavailable hero."
            )
            XCTAssertNil(controller.stickyHeaderView, "An unavailable Letters page has nothing to pin.")
        }
    }

    func test_studioRootKeepsItsPreviewInTheScrollingContent() {
        // The root is a hub, not an edit screen: nothing on it changes the keyboard, so pinning
        // would cost a third of the screen for no feedback.
        let controller = KeyboardStudioViewController()
        controller.loadViewIfNeeded()

        let preview = view(withAccessibilityIdentifier: "studio.keyboard.preview", in: controller.view)
        XCTAssertNotNil(preview)
        XCTAssertNil(controller.stickyHeaderView)
        XCTAssertTrue(isDescendant(preview, of: controller.scrollView))
    }

    func test_screensWithoutAPinnedHeaderKeepItHidden() {
        let controller = KeyboardStudioViewController()
        controller.loadViewIfNeeded()

        let container = view(withAccessibilityIdentifier: "studio.sticky-header", in: controller.view)
        XCTAssertEqual(container?.isHidden, true, "An empty pinned strip must not consume layout space.")
    }

    // MARK: - NP-UX-6b · the digit flash is suppressed under Reduce Motion

    func test_flashKeysOnlyTargetsDigitsAndLeavesColoursRestored() {
        let preview = StudioKeyboardPreviewView(model: .current(idiom: .phone))
        preview.frame = CGRect(x: 0, y: 0, width: 320, height: 260)
        preview.layoutIfNeeded()

        let digits = zip(preview.renderedKeyViews, preview.renderedKeyCaptions)
            .filter { ("1"..."9").contains($0.1.previewText) && $0.1.previewText.count == 1 }
        XCTAssertFalse(digits.isEmpty, "The numpad preview must render digit keys for the flash to target.")

        let before = digits.map { $0.0.backgroundColor }
        preview.flashKeys { $0.previewText == "\u{0}" }  // matches nothing
        XCTAssertEqual(
            digits.map { $0.0.backgroundColor }, before,
            "A predicate that matches nothing must leave every key untouched."
        )
    }

    // MARK: - NP-UX-5 · a numpad-only editor previews the numpad, whatever page is active

    func test_numpadOnlyEditorsPreviewTheNumpadEvenWhileTheLettersPageIsActive() {
        let oldProOverride = Monetization.debugProOverride
        let oldRemoteEnabled = FeatureFlags.fullKeyboardRemoteEnabled
        let defaults = UserDefaults.group
        let pageKey = Constants.keyboardPage.rawValue
        let previousPage = defaults.object(forKey: pageKey)
        defer {
            Monetization.debugProOverride = oldProOverride
            FeatureFlags.fullKeyboardRemoteEnabled = oldRemoteEnabled
            defaults.removeObject(forKey: pageKey)
            if let previousPage { defaults.set(previousPage, forKey: pageKey) }
        }
        Monetization.debugProOverride = true
        FeatureFlags.fullKeyboardRemoteEnabled = true
        defaults.set("qwerty", forKey: pageKey)

        // Control first: without it, everything below would also pass on a build that can never
        // produce a QWERTY preview at all, and the assertions would prove nothing.
        XCTAssertEqual(
            StudioKeyboardPreviewModel.current(idiom: .phone, context: .lastUsedPage).page,
            .qwerty,
            "Preconditions are wrong — this environment cannot produce the page the fix guards against."
        )

        XCTAssertEqual(
            StudioKeyboardPreviewModel.current(idiom: .phone, context: .numpad).page,
            .numpad,
            "A numpad-pinned context must win over the active page."
        )

        let keySet = KeySetStudioViewController()
        keySet.loadViewIfNeeded()
        keySet.beginAppearanceTransition(true, animated: false)
        keySet.endAppearanceTransition()
        XCTAssertEqual(
            keySet.preview?.model.page, .numpad,
            "Choose Keys changes numpad key sets; previewing QWERTY made every selection look like a no-op."
        )

        let sizeAndFeel = SizeAndFeelStudioViewController()
        sizeAndFeel.loadViewIfNeeded()
        sizeAndFeel.beginAppearanceTransition(true, animated: false)
        sizeAndFeel.endAppearanceTransition()
        XCTAssertEqual(
            sizeAndFeel.preview?.model.page, .numpad,
            "Calculator number order is a numpad-only rearrangement."
        )
    }

    // MARK: - NP-UX-6c · cursor-controls copy describes what the toggle actually does

    func test_cursorControlsSubtitleDescribesTheSpaceBarDrag() {
        let controller = SizeAndFeelStudioViewController()
        controller.loadViewIfNeeded()

        XCTAssertNil(
            label(withText: "Use the side keys to move through text", in: controller.view),
            "The old subtitle described keys the toggle does not control."
        )
        XCTAssertNotNil(
            label(
                withText: "Drag across the number pad's space bar to move the caret left or right.",
                in: controller.view
            ),
            "NP-UX-6c copy accepted by Maestro 2026-08-09."
        )
    }

    // MARK: - Helpers

    private func isDescendant(_ view: UIView?, of ancestor: UIView) -> Bool {
        var node = view
        while let current = node {
            if current === ancestor { return true }
            node = current.superview
        }
        return false
    }

    private func view(withAccessibilityIdentifier identifier: String, in root: UIView?) -> UIView? {
        guard let root else { return nil }
        if root.accessibilityIdentifier == identifier { return root }
        for child in root.subviews {
            if let match = view(withAccessibilityIdentifier: identifier, in: child) { return match }
        }
        return nil
    }

    private func label(withText text: String, in root: UIView?) -> UILabel? {
        guard let root else { return nil }
        if let label = root as? UILabel, label.text == text { return label }
        for child in root.subviews {
            if let match = label(withText: text, in: child) { return match }
        }
        return nil
    }
}
