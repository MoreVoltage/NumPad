//
//  OnboardingMockLayoutTests.swift
//  NumPadTests
//
//  `OnboardingMockLayout` is the pure row model behind every onboarding keyboard mock (the
//  mock-accuracy rule — docs/plans/2026-07-16-onboarding-spectacle-plan.md §2): pack row from the
//  shared `PackKeys.symbols(for:)`, then the 3 digit rows with their default slot-key column, then
//  the fixed bottom row, mirroring `Item.all(type:includeSwitchKey:returnKeyTitle:)` (Keyboard-
//  target-only, not visible here) exactly. See NumPad/Views/OnboardingKeyboardMockView.swift.
//

import XCTest
@testable import NumPad

final class OnboardingMockLayoutTests: XCTestCase {

    // MARK: Pack row — sourced from PackKeys, never hand-listed

    func testFinancePackRowMatchesPackKeys() {
        let layout = OnboardingMockLayout.build(pack: .finance)
        XCTAssertEqual(layout.packRow?.map { $0.label }, PackKeys.symbols(for: .finance))
    }

    func testSymbolsProgrammerUnitsCookingPackRowsMatchPackKeys() {
        for pack: KeyboardType in [.symbols, .programmer, .units, .cooking] {
            let layout = OnboardingMockLayout.build(pack: pack)
            XCTAssertEqual(layout.packRow?.map { $0.label }, PackKeys.symbols(for: pack), "mismatch for \(pack)")
        }
    }

    func testPackRowKeysAreTaggedPackKind() {
        let layout = OnboardingMockLayout.build(pack: .finance)
        XCTAssertEqual(layout.packRow?.allSatisfy { $0.kind == .pack }, true)
    }

    func testDateTimePackRowUsesTokenLabels() {
        // PackKeys is empty for Date & Time — its row is the DateTimeTokens short labels, same as
        // the real keyboard. (Added for the PACKS accordion, which renders every pack's row.)
        let layout = OnboardingMockLayout.build(pack: .datetime)
        XCTAssertEqual(layout.packRow?.map { $0.label }, DateTimeTokens.ordered.map { $0.label })
    }

    func testMathPackRowIsPresentEvenThoughPackKeysDoesNotCoverMath() {
        // PackKeys.symbols(for: .math) is empty (Math's row is hand-authored in Item.swift, not
        // PackKeys) — the mock still needs to show it for the WELCOME montage's math scenario.
        let layout = OnboardingMockLayout.build(pack: .math)
        XCTAssertEqual(layout.packRow?.count, 10)
        XCTAssertEqual(layout.packRow?.first?.label, "+")
        XCTAssertEqual(layout.packRow?.allSatisfy { $0.kind == .pack }, true)
    }

    // MARK: No pack row for `.default` / `nil`

    func testDefaultPackHasNoPackRow() {
        XCTAssertNil(OnboardingMockLayout.build(pack: .default).packRow)
    }

    func testNilPackHasNoPackRow() {
        XCTAssertNil(OnboardingMockLayout.build(pack: nil).packRow)
    }

    // MARK: Digit rows + default slot column

    func testNumberRowsMatchDocumentedLayout() {
        let layout = OnboardingMockLayout.build(pack: nil)
        XCTAssertEqual(layout.numberRows.count, 3)
        XCTAssertEqual(layout.numberRows[0].map { $0.label }, ["1", "2", "3", CustomKeys.displayName(for: ",")])
        XCTAssertEqual(layout.numberRows[1].map { $0.label }, ["4", "5", "6", CustomKeys.displayName(for: ".")])
        XCTAssertEqual(layout.numberRows[2].map { $0.label }, ["7", "8", "9", CustomKeys.displayName(for: CustomKeys.spaceToken)])
    }

    func testNumberRowsUseDefaultSlotsRegardlessOfLiveCustomization() {
        // The mock intentionally renders CustomKeys.defaultSlots, not whatever the user has live
        // custom-mapped — onboarding shows the shipped default layout every time.
        XCTAssertEqual(CustomKeys.defaultSlots, [",", ".", CustomKeys.spaceToken])
    }

    func testNumberRowKindsAreDigitsThenSlot() {
        let layout = OnboardingMockLayout.build(pack: nil)
        for row in layout.numberRows {
            XCTAssertEqual(row.map { $0.kind }, [.digit, .digit, .digit, .slot])
        }
    }

    func testNumberRowsAreUnaffectedByPack() {
        XCTAssertEqual(OnboardingMockLayout.build(pack: .finance).numberRows, OnboardingMockLayout.build(pack: nil).numberRows)
    }

    // MARK: Bottom row

    func testBottomRowStructureMatchesDocumentedOrder() {
        let layout = OnboardingMockLayout.build(pack: nil)
        XCTAssertEqual(layout.bottomRow.map { $0.label }, [
            KeyGlyph.packSwitch,
            OnboardingMockLayout.globeLabel,
            "0",
            OnboardingMockLayout.backspaceLabel,
            OnboardingMockLayout.returnLabel
        ])
    }

    func testBottomRowKinds() {
        let layout = OnboardingMockLayout.build(pack: nil)
        XCTAssertEqual(layout.bottomRow.map { $0.kind }, [.function, .function, .digit, .function, .function])
    }
}
