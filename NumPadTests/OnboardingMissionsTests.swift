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
        for entitled in [false, true] {
            XCTAssertEqual(OnboardingMissionEngine.missions(conversionPackEntitled: entitled, fullAccessLikely: false).count, 3)
        }
        XCTAssertEqual(OnboardingMissionEngine.missionCount, 3)
    }

    func testMission1IsAlwaysTheMathMission() {
        for entitled in [false, true] {
            let missions = OnboardingMissionEngine.missions(conversionPackEntitled: entitled, fullAccessLikely: false)
            XCTAssertEqual(missions[0].id, "math")
            XCTAssertEqual(missions[0].highlightToken, "25×4=")
        }
    }

    func testMission2DefaultsToTaxTipWithoutAConversionPackEntitlement() {
        let mission2 = OnboardingMissionEngine.missions(conversionPackEntitled: false, fullAccessLikely: false)[1]
        XCTAssertEqual(mission2.id, "taxtip")
        XCTAssertEqual(mission2.highlightToken, "%")
    }

    func testMission2SwapsToUnitConversionWhenAConversionPackIsEntitled() {
        // Rev 3: keyed on real Units/Cooking entitlement (owned, Pro, or paywall off) — the "="
        // conversion overlay actually works then — not on the defunct free-pack claim.
        let mission2 = OnboardingMissionEngine.missions(conversionPackEntitled: true, fullAccessLikely: false)[1]
        XCTAssertEqual(mission2.id, "convert")
        XCTAssertEqual(mission2.highlightToken, "=")
    }

    func testMission3DefaultsToSnippetsWhenFullAccessIsNotAssumed() {
        let mission3 = OnboardingMissionEngine.missions(conversionPackEntitled: false, fullAccessLikely: false)[2]
        XCTAssertEqual(mission3.id, "snippets")
        XCTAssertEqual(mission3.highlightToken, ".")
    }

    func testMission3SwapsToClipboardWhenFullAccessIsLikely() {
        let mission3 = OnboardingMissionEngine.missions(conversionPackEntitled: false, fullAccessLikely: true)[2]
        XCTAssertEqual(mission3.id, "clipboard")
        XCTAssertEqual(mission3.highlightToken, "0")
    }

    func testMissionTitlesAreNonEmptyAndContainTheirHighlightToken() {
        let missions = OnboardingMissionEngine.missions(conversionPackEntitled: true, fullAccessLikely: true)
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

    // MARK: firstCompletableMissionIndex (one mission per editing change)

    func testOneOverlayInsertionCompletesExactlyOneMission() {
        // Regression: missions ② and ③ share the "grew by 2+" predicate, so a single tax-tip
        // insertion once ticked both checkmarks at once. Only the FIRST incomplete match fires.
        let missions = OnboardingMissionEngine.missions(conversionPackEntitled: false, fullAccessLikely: false)
        let first = OnboardingMissionEngine.firstCompletableMissionIndex(
            missions: missions, completed: ["math"], old: "100", new: "100$8.75")
        XCTAssertEqual(first, 1) // taxtip, NOT taxtip+snippets
    }

    func testSecondOverlayInsertionCompletesTheNextMission() {
        let missions = OnboardingMissionEngine.missions(conversionPackEntitled: false, fullAccessLikely: false)
        let next = OnboardingMissionEngine.firstCompletableMissionIndex(
            missions: missions, completed: ["math", "taxtip"], old: "x", new: "xHELLO")
        XCTAssertEqual(next, 2) // snippets
    }

    func testResolvingMissionOneDoesNotAlsoCompleteTheOverlayMissions() {
        // "25×4=" resolving to "100" grows the text by 3 — mission ① must win the pass, leaving
        // ② and ③ for real overlay discoveries.
        let missions = OnboardingMissionEngine.missions(conversionPackEntitled: false, fullAccessLikely: false)
        let index = OnboardingMissionEngine.firstCompletableMissionIndex(
            missions: missions, completed: [], old: "25×4=", new: "25×4=100")
        XCTAssertEqual(index, 0)
    }

    func testNoMissionCompletesForASingleKeystroke() {
        let missions = OnboardingMissionEngine.missions(conversionPackEntitled: false, fullAccessLikely: false)
        XCTAssertNil(OnboardingMissionEngine.firstCompletableMissionIndex(
            missions: missions, completed: [], old: "2", new: "25"))
    }

    func testAllMissionsCompleteNothingMoreFires() {
        let missions = OnboardingMissionEngine.missions(conversionPackEntitled: false, fullAccessLikely: false)
        XCTAssertNil(OnboardingMissionEngine.firstCompletableMissionIndex(
            missions: missions, completed: ["math", "taxtip", "snippets"], old: "", new: "PASTED"))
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
