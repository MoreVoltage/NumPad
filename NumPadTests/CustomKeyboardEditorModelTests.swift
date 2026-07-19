import XCTest
@testable import NumPad

final class CustomKeyboardEditorModelTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!

    override func setUp() {
        super.setUp()
        suiteName = "test.cke.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)
    }
    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        super.tearDown()
    }

    private final class Counters {
        var notify = 0
        var handedness: [Handedness] = []
        var events: [String] = []
    }

    private typealias Cell = CustomKeyboardEditorModel.Cell

    private func makeModel(stored: CustomKeyboardConfig? = nil,
                           pack: [String] = [],
                           slots: [String] = [",", ".", CustomKeys.spaceToken],
                           handedness: Handedness = .right) -> (CustomKeyboardEditorModel, Counters) {
        let store = CustomKeyboardStore(defaults: defaults)
        if let stored { store.save(stored) }
        let c = Counters()
        let model = CustomKeyboardEditorModel(
            store: store, handedness: handedness, seedPackKeys: pack, seedSlots: slots,
            notify: { c.notify += 1 },
            persistHandedness: { c.handedness.append($0) },
            logEvent: { name, _ in c.events.append(name) })
        return (model, c)
    }

    func testSeedsFromExistingWhenStoreEmpty() {
        let (model, _) = makeModel(pack: ["00", "000"], slots: [",", ".", CustomKeys.spaceToken])
        XCTAssertEqual(model.config.topRow, ["00", "000"])
        XCTAssertEqual(model.config.column1, [",", ".", CustomKeys.spaceToken])
        XCTAssertNil(model.config.column2)
    }

    func testLoadsExistingConfigInsteadOfSeeding() {
        let stored = CustomKeyboardConfig(name: "Saved", topRow: ["X"], column1: nil, column2: nil)
        let (model, _) = makeModel(stored: stored, pack: ["should", "not", "seed"])
        XCTAssertEqual(model.config.topRow, ["X"])
        XCTAssertNil(model.config.column1)
    }

    func testSetEnabledTogglesNilAndEmpty() {
        let (model, _) = makeModel()
        model.setEnabled(.column2, true)
        XCTAssertEqual(model.config.column2, [])
        XCTAssertTrue(model.isEnabled(.column2))
        model.setEnabled(.column2, false)
        XCTAssertNil(model.config.column2)
        XCTAssertFalse(model.isEnabled(.column2))
    }

    func testSetKeyPadsAndCapsLength() {
        let (model, _) = makeModel(slots: [])
        model.setEnabled(.column1, true)
        model.setKey("ABCDEFG", at: Cell(section: .column1, index: 2))
        XCTAssertEqual(model.config.column1, ["", "", "ABCD"])
    }

    func testSetKeyPreservesFunctionToken() {
        let (model, _) = makeModel(slots: [])
        model.setKey(CustomKeys.spaceToken, at: Cell(section: .column1, index: 0))
        XCTAssertEqual(model.key(at: Cell(section: .column1, index: 0)), CustomKeys.spaceToken)
    }

    /// A Key Library date/time chip (`DateTimeTokens.keyToken`, e.g. "{dt:date}") is longer than
    /// `maxKeyLength` — without the `sanitize` bypass it would be silently truncated into garbage.
    func testSetKeyPreservesWrappedDateTimeToken() {
        let (model, _) = makeModel(slots: [])
        let token = DateTimeTokens.keyToken(for: "date")
        model.setKey(token, at: Cell(section: .column1, index: 0))
        XCTAssertEqual(model.key(at: Cell(section: .column1, index: 0)), token)
    }

    func testAppendKeyRespectsCapacityAndReturnsCell() {
        let (model, _) = makeModel(slots: [])
        XCTAssertEqual(model.appendKey("a", to: .column1), Cell(section: .column1, index: 0))
        XCTAssertEqual(model.appendKey("b", to: .column1), Cell(section: .column1, index: 1))
        XCTAssertEqual(model.appendKey("c", to: .column1), Cell(section: .column1, index: 2))
        XCTAssertNil(model.appendKey("d", to: .column1))   // column capacity is 3
        XCTAssertEqual(model.config.column1, ["a", "b", "c"])
    }

    func testAppendKeyIgnoresEmpty() {
        let (model, _) = makeModel(slots: [])
        XCTAssertNil(model.appendKey("   ", to: .column1))
    }

    func testRemoveKey() {
        let (model, _) = makeModel(slots: [])
        model.appendKey("a", to: .column1)
        model.appendKey("b", to: .column1)
        model.removeKey(at: Cell(section: .column1, index: 0))
        XCTAssertEqual(model.config.column1, ["b"])
    }

    func testNextCellAdvancesWithinSectionThenStops() {
        let (model, _) = makeModel(slots: [])
        model.appendKey("a", to: .column1)
        XCTAssertEqual(model.nextCell(after: Cell(section: .column1, index: 0)),
                       Cell(section: .column1, index: 1))
        model.appendKey("b", to: .column1)
        model.appendKey("c", to: .column1)
        XCTAssertNil(model.nextCell(after: Cell(section: .column1, index: 2)))  // at capacity
    }

    func testPersistKeepsEmptyConfigSoDeletionsDoNotResurrect() {
        let (model, _) = makeModel(pack: [], slots: [])
        XCTAssertNil(CustomKeyboardStore(defaults: defaults).load())  // init does not persist
        model.appendKey("a", to: .column1)
        XCTAssertEqual(CustomKeyboardStore(defaults: defaults).load()?.column1, ["a"])
        model.removeKey(at: Cell(section: .column1, index: 0))
        // Regression: clearing storage here made the next editor open re-seed from the Custom
        // Pack / right-side slots, resurrecting keys the user deliberately deleted. The emptied
        // config stays persisted (the keyboard's hasAnyKeys gate still renders the normal layout).
        let stored = CustomKeyboardStore(defaults: defaults).load()
        XCTAssertNotNil(stored)
        XCTAssertEqual(stored?.hasAnyKeys, false)
        // A fresh editor over the same store must show the emptied state, not the seed.
        let (reopened, _) = makeModel(pack: ["should", "not", "seed"], slots: [",", ".", CustomKeys.spaceToken])
        XCTAssertEqual(reopened.config.hasAnyKeys, false)
    }

    func testTypingOverATokenSlotReplacesTheTokenInsteadOfTruncatingIt() {
        // Regression: a secure field that appends rather than clears delivers "{space}5" — the
        // old sanitize length-capped that to the literal garbage key "{spa".
        let (model, _) = makeModel(slots: [])
        model.setEnabled(.column1, true)
        model.setKey(CustomKeys.spaceToken + "5", at: Cell(section: .column1, index: 0))
        XCTAssertEqual(model.key(at: Cell(section: .column1, index: 0)), "5")
        // A bare token still passes through verbatim.
        model.setKey(CustomKeys.spaceToken, at: Cell(section: .column1, index: 1))
        XCTAssertEqual(model.key(at: Cell(section: .column1, index: 1)), CustomKeys.spaceToken)
    }

    // MARK: moveKey (drag-and-drop reorder, Option B)

    func testMoveKeyReordersWithinSection() {
        let (model, _) = makeModel(slots: [])
        model.appendKey("a", to: .column1)
        model.appendKey("b", to: .column1)
        model.appendKey("c", to: .column1)
        model.moveKey(in: .column1, from: 0, to: 2)
        XCTAssertEqual(model.config.column1, ["b", "c", "a"])
    }

    func testMoveKeyPersistsAndNotifies() {
        let (model, c) = makeModel(slots: [])
        model.appendKey("a", to: .column1)
        model.appendKey("b", to: .column1)
        let before = c.notify
        model.moveKey(in: .column1, from: 0, to: 1)
        // Only 2 of 3 slots were filled; moveKey pads to full capacity before reordering (same as
        // setKey), so the persisted array picks up the trailing empty "+" slot.
        XCTAssertEqual(model.config.column1, ["b", "a", ""])
        XCTAssertGreaterThan(c.notify, before)
        XCTAssertEqual(CustomKeyboardStore(defaults: defaults).load()?.column1, ["b", "a", ""])
    }

    func testMoveKeyNoopsWhenSectionDisabled() {
        let (model, c) = makeModel(slots: [])
        XCTAssertNil(model.config.column2)
        let before = c.notify
        model.moveKey(in: .column2, from: 0, to: 1)
        XCTAssertNil(model.config.column2)
        XCTAssertEqual(c.notify, before)
    }

    func testMoveKeyNoopsOnSameIndex() {
        let (model, c) = makeModel(slots: [])
        model.appendKey("a", to: .column1)
        model.appendKey("b", to: .column1)
        let before = c.notify
        model.moveKey(in: .column1, from: 0, to: 0)
        XCTAssertEqual(model.config.column1, ["a", "b"])
        XCTAssertEqual(c.notify, before)
    }

    func testMoveKeyNoopsOnSingleItemSection() {
        let (model, c) = makeModel(slots: [])
        model.appendKey("a", to: .column1)
        let before = c.notify
        model.moveKey(in: .column1, from: 0, to: 0)
        XCTAssertEqual(model.config.column1, ["a"])
        XCTAssertEqual(c.notify, before)
    }

    func testMoveKeyPadsToFullCapacityBeforeMoving() {
        // Column capacity is 3; only slot 0 has ever been set. Moving slot 0 to the end should
        // land it after two padded-in empty slots, not crash or silently no-op.
        let (model, _) = makeModel(slots: [])
        model.setEnabled(.column1, true)
        model.setKey("a", at: Cell(section: .column1, index: 0))
        XCTAssertEqual(model.config.column1, ["a"])
        model.moveKey(in: .column1, from: 0, to: 2)
        XCTAssertEqual(model.config.column1, ["", "", "a"])
    }

    func testMoveKeyOutOfBoundsIsNoop() {
        let (model, c) = makeModel(slots: [])
        model.appendKey("a", to: .column1)
        model.appendKey("b", to: .column1)
        let before = c.notify
        model.moveKey(in: .column1, from: 9, to: 0)
        XCTAssertEqual(model.config.column1, ["a", "b"])
        XCTAssertEqual(c.notify, before)
    }

    func testSetHandednessPersistsAndNotifiesOnce() {
        let (model, c) = makeModel(handedness: .right)
        model.setHandedness(.left)
        XCTAssertEqual(model.handedness, .left)
        XCTAssertEqual(c.handedness, [.left])
        XCTAssertEqual(c.notify, 1)
        model.setHandedness(.left)   // no-op when unchanged
        XCTAssertEqual(c.notify, 1)
    }

    /// The nav-bar toggle (`CustomKeyboardEditorViewController.toggleHandedness`) flips back and
    /// forth repeatedly on the same model instance — each real change must persist and notify.
    func testHandednessRoundTripsBackAndForthAcrossRepeatedToggles() {
        let (model, c) = makeModel(handedness: .right)
        model.setHandedness(.left)
        XCTAssertEqual(model.handedness, .left)
        model.setHandedness(.right)
        XCTAssertEqual(model.handedness, .right)
        model.setHandedness(.left)
        XCTAssertEqual(model.handedness, .left)
        XCTAssertEqual(c.handedness, [.left, .right, .left])
        XCTAssertEqual(c.notify, 3)
    }
}
