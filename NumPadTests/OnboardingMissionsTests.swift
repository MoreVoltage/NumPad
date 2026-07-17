//
//  OnboardingMissionsTests.swift
//  NumPadTests
//
//  Pure-logic tests for the onboarding MISSIONS step: `OnboardingMissionEngine`'s personalization
//  (which mission ② / ③ variant is offered) and its two detection predicates (see
//  docs/plans/2026-07-16-onboarding-spectacle-plan.md §3 step 5, and the heuristics documented on
//  `OnboardingMissionEngine` itself in OnboardingTryItViewController.swift).
//

import XCTest
@testable import NumPad

final class OnboardingMissionsTests: XCTestCase {

    // MARK: Personalization

    func testAlwaysExactlyThreeMissions() {
        XCTAssertEqual(OnboardingMissionEngine.missions(claimedPack: nil, fullAccessLikely: false).count, 3)
        XCTAssertEqual(OnboardingMissionEngine.missionCount, 3)
    }

    func testMission1IsAlwaysTheMathMission() {
        for pack: KeyboardType? in [nil, .finance, .units, .cooking, .programmer] {
            let missions = OnboardingMissionEngine.missions(claimedPack: pack, fullAccessLikely: false)
            XCTAssertEqual(missions[0].id, "math")
            XCTAssertEqual(missions[0].highlightToken, "25×4=")
        }
    }

    func testMission2DefaultsToTaxTipForNonUnitsCookingClaims() {
        for pack: KeyboardType? in [nil, .finance, .symbols, .programmer, .datetime] {
            let mission2 = OnboardingMissionEngine.missions(claimedPack: pack, fullAccessLikely: false)[1]
            XCTAssertEqual(mission2.id, "taxtip")
            XCTAssertEqual(mission2.highlightToken, "%")
        }
    }

    func testMission2SwapsToUnitConversionForUnitsOrCookingClaimants() {
        for pack: KeyboardType in [.units, .cooking] {
            let mission2 = OnboardingMissionEngine.missions(claimedPack: pack, fullAccessLikely: false)[1]
            XCTAssertEqual(mission2.id, "convert")
            XCTAssertEqual(mission2.highlightToken, "=")
        }
    }

    func testMission3DefaultsToSnippetsWhenFullAccessIsNotAssumed() {
        let mission3 = OnboardingMissionEngine.missions(claimedPack: nil, fullAccessLikely: false)[2]
        XCTAssertEqual(mission3.id, "snippets")
        XCTAssertEqual(mission3.highlightToken, ".")
    }

    func testMission3SwapsToClipboardWhenFullAccessIsLikely() {
        let mission3 = OnboardingMissionEngine.missions(claimedPack: nil, fullAccessLikely: true)[2]
        XCTAssertEqual(mission3.id, "clipboard")
        XCTAssertEqual(mission3.highlightToken, "0")
    }

    func testMissionTitlesAreNonEmptyAndContainTheirHighlightToken() {
        let missions = OnboardingMissionEngine.missions(claimedPack: .units, fullAccessLikely: true)
        for mission in missions {
            XCTAssertFalse(mission.title.isEmpty)
            XCTAssertTrue(mission.title.contains(mission.highlightToken), "\(mission.id) title should contain its highlight token")
        }
    }

    // MARK: expressionResultDetected (mission ①)

    func testExpressionResultDetectedTrueForTheLiteralExpressionFollowedByDigits() {
        XCTAssertTrue(OnboardingMissionEngine.expressionResultDetected(old: "25×4=", new: "25×4=100"))
        XCTAssertTrue(OnboardingMissionEngine.expressionResultDetected(old: "25*4=10", new: "25*4=100"))
    }

    func testExpressionResultDetectedTrueForTheEndsWithAnswerFallback() {
        // "25*4=100" checks mission 1 — both via the literal-expression clause AND the "=100"
        // suffix fallback; this covers the fallback in isolation with a non-matching prefix.
        XCTAssertTrue(OnboardingMissionEngine.expressionResultDetected(old: "", new: "25*4=100"))
        XCTAssertTrue(OnboardingMissionEngine.expressionResultDetected(old: "", new: "whatever=100"))
    }

    func testExpressionResultDetectedFalseBeforeAnyDigitFollowsTheExpression() {
        XCTAssertFalse(OnboardingMissionEngine.expressionResultDetected(old: "25×4", new: "25×4="))
        XCTAssertFalse(OnboardingMissionEngine.expressionResultDetected(old: "", new: "25×4=x"))
    }

    func testExpressionResultDetectedFalseForUnrelatedText() {
        XCTAssertFalse(OnboardingMissionEngine.expressionResultDetected(old: "", new: "hello world"))
        XCTAssertFalse(OnboardingMissionEngine.expressionResultDetected(old: "", new: ""))
    }

    // MARK: multiCharacterInsertionDetected (missions ②/③)

    func testMultiCharacterInsertionDetectedFalseForASingleKeystroke() {
        XCTAssertFalse(OnboardingMissionEngine.multiCharacterInsertionDetected(old: "1", new: "12"))
        XCTAssertFalse(OnboardingMissionEngine.multiCharacterInsertionDetected(old: "", new: "5"))
    }

    func testMultiCharacterInsertionDetectedTrueForAMultiCharacterInsertion() {
        // A 5-char insertion (an overlay/snippet paste) does check the mission.
        XCTAssertTrue(OnboardingMissionEngine.multiCharacterInsertionDetected(old: "12", new: "12HELLO"))
        XCTAssertTrue(OnboardingMissionEngine.multiCharacterInsertionDetected(old: "", new: "OK"))
    }

    func testMultiCharacterInsertionDetectedFalseForDeletionsAndNoChange() {
        XCTAssertFalse(OnboardingMissionEngine.multiCharacterInsertionDetected(old: "abc", new: "a"))
        XCTAssertFalse(OnboardingMissionEngine.multiCharacterInsertionDetected(old: "abc", new: "abc"))
    }

    // MARK: allComplete

    func testAllCompleteFalseUntilThreeDistinctMissionIDsHaveFired() {
        XCTAssertFalse(OnboardingMissionEngine.allComplete([]))
        XCTAssertFalse(OnboardingMissionEngine.allComplete(["math"]))
        XCTAssertFalse(OnboardingMissionEngine.allComplete(["math", "taxtip"]))
    }

    func testAllCompleteTrueOnceThreeDistinctMissionIDsHaveFired() {
        XCTAssertTrue(OnboardingMissionEngine.allComplete(["math", "taxtip", "snippets"]))
        XCTAssertTrue(OnboardingMissionEngine.allComplete(["math", "convert", "clipboard"]))
    }
}
