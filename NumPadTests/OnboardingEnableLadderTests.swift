//
//  OnboardingEnableLadderTests.swift
//  NumPadTests
//
//  Pure tests for the ENABLE step's no-luck recovery ladder
//  (`OnboardingEnableStep.presentation(afterUnenabledReturns:)`) — see
//  docs/plans/2026-07-16-onboarding-spectacle-plan.md §3 step 4 / §5.
//

import XCTest
@testable import NumPad

final class OnboardingEnableLadderTests: XCTestCase {

    func testFirstVisitShowsTheWalkthrough() {
        XCTAssertEqual(OnboardingEnableStep.presentation(afterUnenabledReturns: 0), .walkthrough)
    }

    func testOneUnenabledReturnShowsNumberedSteps() {
        XCTAssertEqual(OnboardingEnableStep.presentation(afterUnenabledReturns: 1), .numberedSteps)
    }

    func testTwoUnenabledReturnsShowsTheFullGuide() {
        XCTAssertEqual(OnboardingEnableStep.presentation(afterUnenabledReturns: 2), .fullGuide)
    }

    func testFurtherUnenabledReturnsStayOnTheFullGuide() {
        XCTAssertEqual(OnboardingEnableStep.presentation(afterUnenabledReturns: 3), .fullGuide)
        XCTAssertEqual(OnboardingEnableStep.presentation(afterUnenabledReturns: 10), .fullGuide)
    }

    func testNegativeAttemptsAreTreatedAsZero() {
        XCTAssertEqual(OnboardingEnableStep.presentation(afterUnenabledReturns: -1), .walkthrough)
        XCTAssertEqual(OnboardingEnableStep.presentation(afterUnenabledReturns: Int.min), .walkthrough)
    }
}
