//
//  QwertyTouchTrackerTests.swift
//  NumPadTests
//

import XCTest
@testable import NumPad

final class QwertyTouchTrackerTests: XCTestCase {

    private typealias Tracker = QwertyTouchTracker<String>
    private typealias Action = QwertyTouchTracker<String>.Action

    // MARK: - Fixture

    /// A one-row keyboard of 100pt columns inside y 0...100: three character keys, shift,
    /// a layer key, backspace, and space. Anything outside the band (including y < 0 —
    /// "above the keyboard") routes to nothing, standing in for the view's slop boundary.
    private let centers: [String: CGPoint] = [
        "a": CGPoint(x: 50, y: 50),
        "s": CGPoint(x: 150, y: 50),
        "d": CGPoint(x: 250, y: 50),
        "shift": CGPoint(x: 350, y: 50),
        "123": CGPoint(x: 450, y: 50),
        "backspace": CGPoint(x: 550, y: 50),
        "space": CGPoint(x: 650, y: 50),
    ]
    private let offKeyboard = CGPoint(x: 50, y: -40)

    private func makeTracker() -> Tracker {
        Tracker(routeKey: { point in
            guard point.y >= 0, point.y <= 100, point.x >= 0, point.x < 700 else { return nil }
            switch Int(point.x) / 100 {
            case 0: return "a"
            case 1: return "s"
            case 2: return "d"
            case 3: return "shift"
            case 4: return "123"
            case 5: return "backspace"
            default: return "space"
            }
        }, role: { key in
            switch key {
            case "shift": return .modifier
            case "123": return .layer
            case "backspace": return .backspace
            case "space": return .space
            default: return .character
            }
        })
    }

    private func down(_ tracker: inout Tracker, id: Int = 0, on key: String,
                      at time: TimeInterval = 0) -> [Action] {
        tracker.event(id: id, phase: .began, point: centers[key]!, timestamp: time)
    }

    private func move(_ tracker: inout Tracker, id: Int = 0, to key: String,
                      at time: TimeInterval = 0.05) -> [Action] {
        tracker.event(id: id, phase: .moved, point: centers[key]!, timestamp: time)
    }

    private func moveOff(_ tracker: inout Tracker, id: Int = 0,
                         at time: TimeInterval = 0.05) -> [Action] {
        tracker.event(id: id, phase: .moved, point: offKeyboard, timestamp: time)
    }

    private func up(_ tracker: inout Tracker, id: Int = 0, on key: String,
                    at time: TimeInterval = 0.1) -> [Action] {
        tracker.event(id: id, phase: .ended, point: centers[key]!, timestamp: time)
    }

    private func upOff(_ tracker: inout Tracker, id: Int = 0,
                       at time: TimeInterval = 0.1) -> [Action] {
        tracker.event(id: id, phase: .ended, point: offKeyboard, timestamp: time)
    }

    private func systemCancel(_ tracker: inout Tracker, id: Int = 0,
                              at time: TimeInterval = 0.1) -> [Action] {
        tracker.event(id: id, phase: .cancelled, point: offKeyboard, timestamp: time)
    }

    // MARK: - Single tap

    func testSingleTapEmitsHighlightPreviewThenCommitReleaseInOrder() {
        var tracker = makeTracker()
        XCTAssertEqual(down(&tracker, on: "a"), [.highlight("a"), .showPreview("a")])
        XCTAssertEqual(up(&tracker, on: "a"), [.commit("a"), .release("a")])
        XCTAssertTrue(tracker.activeTouchIDs.isEmpty)
    }

    // MARK: - Slide retarget

    func testSlideRetargetCommitsTheReleasedKey() {
        var tracker = makeTracker()
        _ = down(&tracker, on: "a")
        XCTAssertEqual(move(&tracker, to: "s"), [.retarget(from: "a", to: "s")])
        XCTAssertEqual(up(&tracker, on: "s"), [.commit("s"), .release("s")])
    }

    func testLiftOnANewKeyRetargetsBeforeCommitting() {
        // The lift location counts even with no interim move event.
        var tracker = makeTracker()
        _ = down(&tracker, on: "a")
        XCTAssertEqual(up(&tracker, on: "s"),
                       [.retarget(from: "a", to: "s"), .commit("s"), .release("s")])
    }

    func testMovingWithinTheSameKeyEmitsNothing() {
        var tracker = makeTracker()
        _ = down(&tracker, on: "a")
        XCTAssertEqual(move(&tracker, to: "a"), [])
    }

    // MARK: - Sliding off the keyboard

    func testSlideOffKeyboardKeepsKeyHeldAndReleaseCancels() {
        var tracker = makeTracker()
        _ = down(&tracker, on: "a")
        XCTAssertEqual(moveOff(&tracker), [], "leaving keeps the last key highlighted")
        XCTAssertEqual(tracker.info(for: 0)?.isOutside, true)
        XCTAssertEqual(upOff(&tracker), [.cancel("a")])
    }

    func testSlideOffThenBackOnResumesAndCommits() {
        var tracker = makeTracker()
        _ = down(&tracker, on: "a")
        _ = moveOff(&tracker)
        XCTAssertEqual(move(&tracker, to: "a"), [])
        XCTAssertEqual(tracker.info(for: 0)?.isOutside, false)
        XCTAssertEqual(up(&tracker, on: "a"), [.commit("a"), .release("a")])
    }

    func testCharacterSlideOntoASpecialKeyIsOutsideAndReleaseCancels() {
        // The native keyboard never lets a letter slide commit a modifier/special key.
        var tracker = makeTracker()
        _ = down(&tracker, on: "a")
        XCTAssertEqual(move(&tracker, to: "backspace"), [])
        XCTAssertEqual(tracker.info(for: 0)?.isOutside, true)
        XCTAssertEqual(up(&tracker, on: "backspace"), [.cancel("a")])
    }

    // MARK: - Rollover

    func testRolloverInterleavedCommitsInUpOrder() {
        var tracker = makeTracker()
        _ = down(&tracker, id: 1, on: "a", at: 0)
        _ = down(&tracker, id: 2, on: "s", at: 0.03)
        XCTAssertEqual(up(&tracker, id: 1, on: "a", at: 0.06), [.commit("a"), .release("a")])
        XCTAssertEqual(up(&tracker, id: 2, on: "s", at: 0.09), [.commit("s"), .release("s")])
    }

    func testRolloverNestedCommitsInUpOrder() {
        // Second finger both lands AND lifts while the first is still down.
        var tracker = makeTracker()
        _ = down(&tracker, id: 1, on: "a", at: 0)
        _ = down(&tracker, id: 2, on: "s", at: 0.03)
        XCTAssertEqual(up(&tracker, id: 2, on: "s", at: 0.05), [.commit("s"), .release("s")])
        XCTAssertEqual(up(&tracker, id: 1, on: "a", at: 0.09), [.commit("a"), .release("a")])
    }

    func testSecondTouchDownDoesNotDisturbTheFirst() {
        var tracker = makeTracker()
        _ = down(&tracker, id: 1, on: "a", at: 0)
        let before = tracker.info(for: 1)
        let actions = down(&tracker, id: 2, on: "s", at: 0.03)
        XCTAssertEqual(actions, [.highlight("s"), .showPreview("s")],
                       "the second touch's actions must never reference the first key")
        XCTAssertEqual(tracker.info(for: 1), before)
        XCTAssertEqual(tracker.activeTouchIDs, [1, 2])
    }

    // MARK: - Modifier / layer slides

    func testLayerKeySlideCommitsViaModifierSlideWithRestore() {
        var tracker = makeTracker()
        XCTAssertEqual(down(&tracker, on: "123"), [.specialDown("123")])
        XCTAssertEqual(move(&tracker, to: "a"), [.highlight("a"), .showPreview("a")])
        XCTAssertEqual(up(&tracker, on: "a"),
                       [.commitViaModifierSlide(character: "a", restoreFrom: "123"),
                        .release("a"),
                        .release("123")])
    }

    func testShiftPressAndReleaseOnShiftIsANormalTap() {
        var tracker = makeTracker()
        XCTAssertEqual(down(&tracker, on: "shift"), [.specialDown("shift")])
        XCTAssertEqual(up(&tracker, on: "shift"), [.specialUp("shift", inside: true)])
    }

    func testShiftSlideToCharacterCommitsViaModifierSlide() {
        var tracker = makeTracker()
        _ = down(&tracker, on: "shift")
        _ = move(&tracker, to: "d")
        XCTAssertEqual(up(&tracker, on: "d"),
                       [.commitViaModifierSlide(character: "d", restoreFrom: "shift"),
                        .release("d"),
                        .release("shift")])
    }

    func testModifierSlideRetargetsBetweenCharacters() {
        var tracker = makeTracker()
        _ = down(&tracker, on: "123")
        _ = move(&tracker, to: "a")
        XCTAssertEqual(move(&tracker, to: "s"), [.retarget(from: "a", to: "s")])
        XCTAssertEqual(up(&tracker, on: "s"),
                       [.commitViaModifierSlide(character: "s", restoreFrom: "123"),
                        .release("s"),
                        .release("123")])
    }

    func testModifierSlideBackToOriginCancelsTheCharacter() {
        var tracker = makeTracker()
        _ = down(&tracker, on: "shift")
        _ = move(&tracker, to: "a")
        XCTAssertEqual(move(&tracker, to: "shift"), [.cancel("a")])
        XCTAssertEqual(up(&tracker, on: "shift"), [.specialUp("shift", inside: true)])
    }

    // MARK: - Special keys (backspace, space, return, ...)

    func testSpecialKeyEmitsDownAndUpInside() {
        var tracker = makeTracker()
        XCTAssertEqual(down(&tracker, on: "backspace"), [.specialDown("backspace")])
        XCTAssertEqual(up(&tracker, on: "backspace"),
                       [.specialUp("backspace", inside: true)])
    }

    func testSpecialKeyReleasedElsewhereEmitsUpOutside() {
        var tracker = makeTracker()
        _ = down(&tracker, on: "backspace")
        XCTAssertEqual(upOff(&tracker), [.specialUp("backspace", inside: false)])
    }

    func testSpaceRoleGetsSpecialSemanticsNotRetargeting() {
        var tracker = makeTracker()
        XCTAssertEqual(down(&tracker, on: "space"), [.specialDown("space")])
        XCTAssertEqual(move(&tracker, to: "d"), [], "special keys never retarget")
        XCTAssertEqual(up(&tracker, on: "d"), [.specialUp("space", inside: false)])
    }

    // MARK: - Cancellation

    func testCancelledPhaseCancelsACharacterTouch() {
        var tracker = makeTracker()
        _ = down(&tracker, on: "a")
        XCTAssertEqual(systemCancel(&tracker), [.cancel("a")])
        XCTAssertTrue(tracker.activeTouchIDs.isEmpty)
    }

    func testCancelledPhaseCancelsSpecialAndModifierTouches() {
        var tracker = makeTracker()
        _ = down(&tracker, id: 1, on: "backspace")
        XCTAssertEqual(systemCancel(&tracker, id: 1), [.specialCancel("backspace")])

        _ = down(&tracker, id: 2, on: "123")
        _ = move(&tracker, id: 2, to: "a")
        XCTAssertEqual(systemCancel(&tracker, id: 2),
                       [.cancel("a"), .specialCancel("123")],
                       "a mid-slide cancel must clear the pending character too")
    }

    func testEventsForUnknownTouchIDsAreIgnored() {
        var tracker = makeTracker()
        XCTAssertEqual(move(&tracker, id: 9, to: "a"), [])
        XCTAssertEqual(up(&tracker, id: 9, on: "a"), [])
        XCTAssertEqual(systemCancel(&tracker, id: 9), [])
    }

    func testDuplicateBeganCancelsThePreviousTouchFirst() {
        var tracker = makeTracker()
        _ = down(&tracker, on: "a")
        XCTAssertEqual(down(&tracker, on: "s"),
                       [.cancel("a"), .highlight("s"), .showPreview("s")])
    }

    // MARK: - Reset

    func testResetClearsAllState() {
        var tracker = makeTracker()
        _ = down(&tracker, id: 1, on: "a")
        _ = down(&tracker, id: 2, on: "shift")
        tracker.reset()
        XCTAssertTrue(tracker.activeTouchIDs.isEmpty)
        XCTAssertEqual(up(&tracker, id: 1, on: "a"), [])
        XCTAssertNil(tracker.info(for: 2))
    }

    // MARK: - Dwell info / alternates handoff

    func testDwellInfoReportsNoRetargetForAStationaryTouch() {
        var tracker = makeTracker()
        _ = down(&tracker, on: "a", at: 10)
        _ = move(&tracker, to: "a", at: 10.3)
        let info = tracker.info(for: 0)
        XCTAssertEqual(info?.beganKey, "a")
        XCTAssertEqual(info?.currentKey, "a")
        XCTAssertEqual(info?.beganAt, 10)
        XCTAssertEqual(info?.hasRetargeted, false)
        XCTAssertEqual(info?.isOutside, false)
        XCTAssertEqual(info?.isModifierSlide, false)
    }

    func testDwellInfoReportsRetargetAfterASlide() {
        var tracker = makeTracker()
        _ = down(&tracker, on: "a")
        _ = move(&tracker, to: "s")
        XCTAssertEqual(tracker.info(for: 0)?.hasRetargeted, true)
    }

    func testDetachHandsTheTouchOffWithoutCommitOrCancel() {
        var tracker = makeTracker()
        _ = down(&tracker, on: "a", at: 5)
        XCTAssertEqual(tracker.detach(0), "a")
        XCTAssertTrue(tracker.activeTouchIDs.isEmpty)
        XCTAssertEqual(up(&tracker, on: "a"), [],
                       "a detached touch's lift must not type — the callout flow owns it")
    }
}
