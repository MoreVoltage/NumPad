//
//  OwnerUXWaveBTests.swift
//  NumPadTests
//
//  Wave B of the 2026-08-09 owner UX feedback: Studio chrome on the Features/Help destinations
//  (NP-UX-B1), the one-shot "Your keyboard is ready" hero (NP-UX-B2), and the Typing & Behavior
//  rewrite (NP-UX-B3).
//

import XCTest
@testable import NumPad

final class OwnerUXWaveBTests: XCTestCase {

    private let readyKey = Constants.keyboardReadyConfirmationShown.rawValue
    private var previousReadyFlag: Any?

    override func setUp() {
        super.setUp()
        previousReadyFlag = UserDefaults.group.object(forKey: readyKey)
        UserDefaults.group.removeObject(forKey: readyKey)
    }

    override func tearDown() {
        UserDefaults.group.removeObject(forKey: readyKey)
        if let previousReadyFlag { UserDefaults.group.set(previousReadyFlag, forKey: readyKey) }
        super.tearDown()
    }

    // MARK: - NP-UX-B1 · destinations use the Studio chrome

    func test_featuresAndHelpDestinationsAreStudioScreens() {
        // The hubs were already Studio; these are the screens they push, which is what the owner
        // saw as "old appearance".
        XCTAssertTrue(PrivacyViewController() is StudioScreenViewController)
        XCTAssertTrue(TypingBehaviorViewController() is StudioScreenViewController)
        XCTAssertTrue(FeaturesGuideViewController() is StudioScreenViewController)
        XCTAssertTrue(SnippetsViewController() is StudioScreenViewController)
    }

    func test_privacyClaimStringsAreUnchangedByTheRestyle() {
        // The wording is frozen until the owner approves Nectar's consolidation (residual P2).
        // A restyle that quietly edits a privacy claim is the failure this guards against.
        let controller = PrivacyViewController()
        controller.loadViewIfNeeded()

        for claim in [
            "NumPad never records or transmits what you type. Usage analytics are anonymous and never include typed content.",
            "Haptics, key click sounds, and on‑device clipboard history. Clipboard history is stored only on this device and is cleared automatically.",
            "iOS shows a generic message for all third‑party keyboards."
        ] {
            XCTAssertNotNil(
                label(withText: claim, in: controller.view),
                "Privacy claim missing or reworded: \(claim.prefix(40))…"
            )
        }
    }

    // MARK: - NP-UX-B2 · the ready confirmation is news exactly once

    func test_readyHeroShowsOnTheFirstCompletedSetupAndIsQuietAfterwards() {
        let first = KeyboardStudioViewController(keyboardReady: { true })
        first.loadViewIfNeeded()
        let firstHero = view(withAccessibilityIdentifier: "studio.keyboard.status", in: first.view)
        XCTAssertEqual(firstHero?.isHidden, false, "The first completed setup must be confirmed.")
        XCTAssertTrue(
            KeyboardStudioViewController.ReadyConfirmation.hasBeenShown,
            "Showing the confirmation must record that it was shown."
        )

        // A second launch: same state, but the news is stale now.
        let second = KeyboardStudioViewController(keyboardReady: { true })
        second.loadViewIfNeeded()
        let secondHero = view(withAccessibilityIdentifier: "studio.keyboard.status", in: second.view)
        XCTAssertEqual(secondHero?.isHidden, true, "The ready hero must be quiet on later launches.")
    }

    func test_readyHeroStaysVisibleForTheWholeSessionItAppearsIn() {
        // refreshReadiness runs again on every appearance. Recording "shown" must not make the hero
        // vanish out from under someone who is looking at it.
        let controller = KeyboardStudioViewController(keyboardReady: { true })
        controller.loadViewIfNeeded()
        controller.beginAppearanceTransition(true, animated: false)
        controller.endAppearanceTransition()

        let hero = view(withAccessibilityIdentifier: "studio.keyboard.status", in: controller.view)
        XCTAssertEqual(hero?.isHidden, false)
    }

    func test_unfinishedSetupAlwaysShowsRepairAndRearmsTheConfirmation() {
        UserDefaults.group.set(true, forKey: readyKey)

        let controller = KeyboardStudioViewController(keyboardReady: { false })
        controller.loadViewIfNeeded()

        let hero = view(withAccessibilityIdentifier: "studio.keyboard.status", in: controller.view)
        XCTAssertEqual(hero?.isHidden, false, "Setup that still needs finishing must always say so.")
        XCTAssertFalse(
            KeyboardStudioViewController.ReadyConfirmation.hasBeenShown,
            "Setup lapsing must re-arm the confirmation so finishing again is acknowledged."
        )
    }

    // MARK: - NP-UX-B3 · Typing & Behavior

    func test_typingBehaviourDropsTheThreeControlsSizeAndFeelAlreadyOwns() {
        // All three wrote the *same* defaults keys as Size & Feel — two switches, one setting.
        for duplicated in [BehaviorSetting.haptics, .keyClickSound, .cursorControls] {
            XCTAssertFalse(
                BehaviorSetting.typingBehaviorRows.contains(duplicated),
                "\(duplicated.rawValue) is owned by Size & Feel and must not appear here too."
            )
        }
        XCTAssertEqual(
            BehaviorSetting.typingBehaviorRows,
            [.repurposeNextKey, .inlineCalculator, .liveMathPreview, .smartPackDefaulting, .resultTape]
        )
    }

    func test_everyPresentedBehaviourRowCarriesADescription() {
        let controller = TypingBehaviorViewController()
        controller.loadViewIfNeeded()

        for setting in BehaviorSetting.typingBehaviorRows {
            let subtitle = setting.subtitle
            XCTAssertNotNil(subtitle, "\(setting.rawValue) has no description — the owner's complaint.")
            XCTAssertFalse(subtitle?.isEmpty ?? true)
            XCTAssertNotNil(
                label(withText: subtitle ?? "", in: controller.view),
                "\(setting.rawValue)'s description must actually render, not be set on a label that has none."
            )
        }
    }

    func test_removedBehaviourRowsAreAbsentFromTheRenderedScreen() {
        let controller = TypingBehaviorViewController()
        controller.loadViewIfNeeded()

        for removed in [BehaviorSetting.haptics, .keyClickSound, .cursorControls] {
            XCTAssertNil(
                view(withAccessibilityIdentifier: "typing-behavior.\(removed.rawValue)", in: controller.view),
                "\(removed.rawValue) still renders on Typing & Behavior."
            )
            XCTAssertNil(removed.subtitle, "A row this screen no longer shows should carry no copy.")
        }
    }

    func test_behaviourSettingsThemselvesSurviveTheDeDupe() {
        // The de-dupe is presentational. Losing the cases would silently drop real settings.
        XCTAssertEqual(BehaviorSetting.allCases.count, 8)
        for setting in BehaviorSetting.allCases {
            XCTAssertFalse(setting.title.isEmpty)
            XCTAssertFalse(setting.symbolName.isEmpty)
        }
    }

    // MARK: - Helpers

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
