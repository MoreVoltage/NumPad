import UIKit
import XCTest
@testable import NumPad

@MainActor
final class EmojiKeyboardViewTests: XCTestCase {
    private final class DelegateSpy: EmojiKeyboardViewDelegate {
        var typingRequests = 0
        var searchRequests = 0
        var nextKeyboardRequests = 0
        var deleteRequests = 0
        var selectedSequences: [String] = []
        var globeButtons: [UIButton] = []

        func emojiKeyboardViewDidRequestTyping(_ view: EmojiKeyboardView) {
            typingRequests += 1
        }

        func emojiKeyboardViewDidRequestSearch(_ view: EmojiKeyboardView) {
            searchRequests += 1
        }

        func emojiKeyboardViewDidRequestNextKeyboard(_ view: EmojiKeyboardView) {
            nextKeyboardRequests += 1
        }

        func emojiKeyboardViewDidRequestDelete(_ view: EmojiKeyboardView) {
            deleteRequests += 1
        }

        func emojiKeyboardView(_ view: EmojiKeyboardView, didSelect sequence: String) {
            selectedSequences.append(sequence)
        }

        func emojiKeyboardView(_ view: EmojiKeyboardView, didCreateGlobe button: UIButton) {
            globeButtons.append(button)
        }
    }

    private let items = [
        EmojiKeyboardItem(catalogIndex: 0, sequence: "😀", category: .smileys,
                          accessibilityLabel: "grinning face", variants: []),
        EmojiKeyboardItem(catalogIndex: 1, sequence: "👍", category: .people,
                          accessibilityLabel: "thumbs up", variants: [
                            EmojiKeyboardVariant(sequence: "👍🏻", accessibilityLabel: "thumbs up: light skin tone"),
                            EmojiKeyboardVariant(sequence: "👍🏽", accessibilityLabel: "thumbs up: medium skin tone"),
                          ]),
        EmojiKeyboardItem(catalogIndex: 2, sequence: "👍🏻", category: .people,
                          accessibilityLabel: "thumbs up: light skin tone", variants: []),
        EmojiKeyboardItem(catalogIndex: 3, sequence: "👍🏽", category: .people,
                          accessibilityLabel: "thumbs up: medium skin tone", variants: []),
        EmojiKeyboardItem(catalogIndex: 4, sequence: "👋", category: .people,
                          accessibilityLabel: "waving hand", variants: [
                            EmojiKeyboardVariant(sequence: "👋🏿", accessibilityLabel: "waving hand: dark skin tone"),
                          ]),
        EmojiKeyboardItem(catalogIndex: 5, sequence: "👋🏿", category: .people,
                          accessibilityLabel: "waving hand: dark skin tone", variants: []),
        EmojiKeyboardItem(catalogIndex: 6, sequence: "🐝", category: .animals,
                          accessibilityLabel: "honeybee", variants: []),
    ]

    private func familySearchIndex() throws -> EmojiSearchIndex {
        let payload: [String: Any] = [
            "cldrVersion": "40",
            "locale": "en",
            "annotations": [
                ["catalogIndex": 0, "name": "grinning face", "keywords": ["face"]],
                ["catalogIndex": 1, "name": "thumbs up", "keywords": ["hand"]],
                ["catalogIndex": 2, "name": "thumbs up: light skin tone", "keywords": ["hand", "light skin tone"]],
                ["catalogIndex": 3, "name": "thumbs up: medium skin tone", "keywords": ["hand", "medium skin tone"]],
                ["catalogIndex": 4, "name": "waving hand", "keywords": ["hand"]],
                ["catalogIndex": 5, "name": "waving hand: dark skin tone", "keywords": ["hand", "dark skin tone"]],
                ["catalogIndex": 6, "name": "honeybee", "keywords": ["bee"]],
            ],
        ]
        return try EmojiSearchIndex(
            data: JSONSerialization.data(withJSONObject: payload, options: [.sortedKeys]),
            catalogCount: items.count
        )
    }

    func testInitialCategoryUsesRecentsWhenNonEmptyAndSmileysOtherwise() {
        let withRecents = EmojiKeyboardView(items: items, recents: ["🐝", "😀"])
        XCTAssertEqual(withRecents.selectedCategory, .recents)
        XCTAssertEqual(withRecents.visibleItems.map(\.sequence), ["🐝", "😀"])

        let withoutRecents = EmojiKeyboardView(items: items, recents: [])
        XCTAssertEqual(withoutRecents.selectedCategory, .catalog(.smileys))
        XCTAssertEqual(withoutRecents.visibleItems.map(\.sequence), ["😀"])
    }

    func testInsertOnlyRecentsRefreshAddsAndReordersCategoryWithoutRebuildingCatalog() {
        let view = EmojiKeyboardView(items: items, recents: [])
        XCTAssertFalse(view.categorySelections.contains(.recents))

        view.updateRecents(["🐝", "😀"])
        XCTAssertEqual(view.categorySelections.first, .recents)
        view.showCategory(.recents, moveAccessibilityFocus: false)
        XCTAssertEqual(view.visibleItems.map(\.sequence), ["🐝", "😀"])

        view.updateRecents(["😀", "🐝"])
        XCTAssertEqual(view.selectedCategory, .recents)
        XCTAssertEqual(view.visibleItems.map(\.sequence), ["😀", "🐝"])
        XCTAssertEqual(view.categorySelections.count, EmojiCategory.allCases.count + 1)
    }

    func testCatalogCategoryRendersOneBasePerVariantFamily() {
        let view = EmojiKeyboardView(items: items, recents: [])

        view.showCategory(.catalog(.people), moveAccessibilityFocus: false)

        XCTAssertEqual(view.visibleItems.map(\.sequence), ["👍", "👋"])
    }

    func testBundledPeopleCatalogProjectsTo361FamilyRootsWithoutDroppingIdentityRecords() throws {
        let url = try XCTUnwrap(
            Bundle.main.url(forResource: "emoji_browse_v14", withExtension: "json")
        )
        let catalog = try EmojiCatalog(data: Data(contentsOf: url))
        let bundledItems = catalog.entries.enumerated().map { index, entry in
            EmojiKeyboardItem(
                catalogIndex: index,
                sequence: entry.sequence,
                category: entry.category,
                accessibilityLabel: entry.sequence,
                variants: entry.variantIndices.map { variantIndex in
                    let variant = catalog.entries[variantIndex]
                    return EmojiKeyboardVariant(
                        sequence: variant.sequence,
                        accessibilityLabel: variant.sequence
                    )
                }
            )
        }
        let view = EmojiKeyboardView(items: bundledItems, recents: [])

        view.showCategory(.catalog(.people), moveAccessibilityFocus: false)

        XCTAssertEqual(catalog.entries.count, 3_624)
        XCTAssertEqual(catalog.entries.filter { $0.category == .people }.count, 2_136)
        XCTAssertEqual(view.visibleItems.count, 361)
        XCTAssertTrue(view.visibleItems.contains { $0.sequence == "👋" })
        XCTAssertFalse(view.visibleItems.contains { $0.sequence == "👋🏻" })
    }

    func testGenericSearchResultsDeduplicateVariantHitsToFamilyRoots() throws {
        let view = EmojiKeyboardView(items: items, recents: [])
        let search = try familySearchIndex()

        view.showFiltered(
            catalogIndices: search.allResults(for: "hand"),
            query: "hand",
            moveAccessibilityFocus: false
        )

        XCTAssertEqual(view.visibleItems.map(\.sequence), ["👋", "👍"])
    }

    func testToneSearchResultMapsToItsBaseFamily() throws {
        let view = EmojiKeyboardView(items: items, recents: [])
        let search = try familySearchIndex()

        view.showFiltered(
            catalogIndices: search.allResults(for: "dark skin tone"),
            query: "dark skin tone",
            moveAccessibilityFocus: false
        )

        XCTAssertEqual(view.visibleItems.map(\.sequence), ["👋"])
    }

    func testRecentsPreserveTheExactInsertedVariantOutsideFamilyProjection() {
        let view = EmojiKeyboardView(items: items, recents: ["👋🏿"])

        XCTAssertEqual(view.selectedCategory, .recents)
        XCTAssertEqual(view.visibleItems.map(\.sequence), ["👋🏿"])
    }

    func testCleanEntryLeavesAStaleFilterForRecentsOrSmileys() {
        let withRecents = EmojiKeyboardView(items: items, recents: ["🐝"])
        withRecents.showFiltered(
            catalogIndices: [0],
            query: "face",
            moveAccessibilityFocus: false
        )
        withRecents.showDefaultCategoryForEntry()
        XCTAssertEqual(withRecents.selectedCategory, .recents)
        XCTAssertEqual(withRecents.visibleItems.map(\.sequence), ["🐝"])

        let withoutRecents = EmojiKeyboardView(items: items, recents: [])
        withoutRecents.showFiltered(
            catalogIndices: [1],
            query: "bee",
            moveAccessibilityFocus: false
        )
        withoutRecents.showDefaultCategoryForEntry()
        XCTAssertEqual(withoutRecents.selectedCategory, .catalog(.smileys))
        XCTAssertEqual(withoutRecents.visibleItems.map(\.sequence), ["😀"])
    }

    func testFilteredEmptyStateIsAccessibleAndBecomesTheFocusTarget() {
        let view = EmojiKeyboardView(items: items, recents: [])
        view.showFiltered(catalogIndices: [], query: "unicorn", moveAccessibilityFocus: true)

        XCTAssertEqual(view.selectedCategory, .filtered(query: "unicorn"))
        XCTAssertTrue(view.visibleItems.isEmpty)
        XCTAssertFalse(view.emptyStateLabel.isHidden)
        XCTAssertTrue(view.emptyStateLabel.isAccessibilityElement)
        XCTAssertEqual(view.emptyStateLabel.accessibilityLabel,
                       NSLocalizedString("No emoji found", comment: "empty emoji search result"))
        XCTAssertTrue(view.lastAccessibilityFocusTarget === view.emptyStateLabel)
    }

    func testToolbarActionsRemainSeparateAndGlobeIsExposedForHostWiring() {
        let view = EmojiKeyboardView(items: items, recents: [])
        let delegate = DelegateSpy()
        view.delegate = delegate
        view.frame = CGRect(x: 0, y: 0, width: 320, height: 260)
        view.layoutIfNeeded()

        view.typingButton.sendActions(for: .touchUpInside)
        view.searchButton.sendActions(for: .touchUpInside)
        view.globeButton.sendActions(for: .touchUpInside)
        view.backspaceButton.sendActions(for: .touchUpInside)

        XCTAssertEqual(delegate.typingRequests, 1)
        XCTAssertEqual(delegate.searchRequests, 1)
        XCTAssertEqual(delegate.nextKeyboardRequests, 1)
        XCTAssertEqual(delegate.deleteRequests, 1)
        XCTAssertEqual(delegate.globeButtons.count, 1)
        XCTAssertTrue(delegate.globeButtons.first === view.globeButton)
        XCTAssertTrue([view.typingButton, view.searchButton, view.globeButton, view.backspaceButton]
            .allSatisfy { $0.bounds.width >= 44 && $0.bounds.height >= 44 })
        XCTAssertEqual(
            (view.accessibilityElements?.prefix(4).compactMap { $0 as? UIButton }) ?? [],
            [view.typingButton, view.searchButton, view.globeButton, view.backspaceButton]
        )
    }

    func testCollectionSelectionReturnsTheExactCatalogSequence() {
        let view = EmojiKeyboardView(items: items, recents: [])
        let delegate = DelegateSpy()
        view.delegate = delegate
        view.showCategory(.catalog(.people), moveAccessibilityFocus: false)

        view.collectionView.delegate?.collectionView?(
            view.collectionView,
            didSelectItemAt: IndexPath(item: 0, section: 0)
        )

        XCTAssertEqual(delegate.selectedSequences, ["👍"])
    }

    func testReusableCellUsesExactSequenceCLDRLabelAndVariantAction() throws {
        let view = EmojiKeyboardView(items: items, recents: [])
        view.frame = CGRect(x: 0, y: 0, width: 320, height: 260)
        view.showCategory(.catalog(.people), moveAccessibilityFocus: false)
        view.layoutIfNeeded()

        let cell = try XCTUnwrap(
            view.collectionView.dataSource?.collectionView(
                view.collectionView,
                cellForItemAt: IndexPath(item: 0, section: 0)
            ) as? EmojiCollectionViewCell
        )
        XCTAssertEqual(cell.reuseIdentifier, EmojiCollectionViewCell.reuseIdentifier)
        XCTAssertEqual(cell.sequenceLabel.text, "👍")
        XCTAssertEqual(cell.accessibilityLabel, "thumbs up")
        XCTAssertEqual(
            cell.accessibilityHint,
            NSLocalizedString("Variants available", comment: "emoji skin-tone variant accessibility hint")
        )
        XCTAssertTrue(cell.accessibilityTraits.contains(.button))
        XCTAssertEqual(
            cell.accessibilityCustomActions?.map(\.name),
            [NSLocalizedString("Choose skin tone", comment: "emoji variant accessibility action")]
        )

        XCTAssertTrue(cell.performVariantAccessibilityAction())
        XCTAssertNotNil(view.modifierChooser)
        XCTAssertTrue(view.modifierChooser?.superview === view)
        XCTAssertTrue(view.bounds.contains(view.modifierChooser?.panelFrame ?? .null))
    }

    func testCategorySelectionIsOrderedSelectedAndMovesFocusDeliberately() throws {
        let view = EmojiKeyboardView(items: items, recents: ["😀"])
        view.frame = CGRect(x: 0, y: 0, width: 320, height: 260)
        view.layoutIfNeeded()

        XCTAssertEqual(view.categorySelections.first, .recents)
        XCTAssertEqual(Array(view.categorySelections.dropFirst()),
                       EmojiCategory.allCases.map(EmojiKeyboardCategory.catalog))
        let animals = try XCTUnwrap(view.categoryButton(for: .catalog(.animals)))
        view.showCategory(.catalog(.animals), moveAccessibilityFocus: true)

        XCTAssertTrue(animals.accessibilityTraits.contains(.selected))
        XCTAssertEqual(view.visibleItems.map(\.sequence), ["🐝"])
        XCTAssertTrue(view.lastAccessibilityFocusTarget === view.headingLabel)
        XCTAssertEqual(view.accessibilityElements?.first as? UIButton, view.typingButton)
    }

    func testSearchHeaderExposesLocalizedLabelAndLiveQueryValue() {
        let header = EmojiSearchHeaderView()
        header.update(query: "happy face")

        XCTAssertTrue(header.isAccessibilityElement)
        XCTAssertEqual(header.accessibilityLabel,
                       NSLocalizedString("Emoji search", comment: "emoji search header"))
        XCTAssertEqual(header.accessibilityValue, "happy face")
        XCTAssertEqual(header.queryLabel.text, "happy face")
    }
}
