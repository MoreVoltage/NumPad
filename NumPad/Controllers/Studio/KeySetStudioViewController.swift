//
//  KeySetStudioViewController.swift
//  NumPad
//

import UIKit

final class KeySetStudioViewController: StudioScreenViewController {
    private let writer: StudioSettingsWriter
    private let catalog: StudioKeySetCatalog
    private let showsInlinePreview: Bool
    /// Exposed for regression tests, matching `KeyboardStudioViewController.preview`.
    private(set) var preview: StudioKeyboardPreviewView?
    private var choicesCard: StudioCard?

    init(writer: StudioSettingsWriter = StudioSettingsWriter(), catalog: StudioKeySetCatalog = StudioKeySetCatalog(), showsInlinePreview: Bool = true) {
        self.writer = writer
        self.catalog = catalog
        self.showsInlinePreview = showsInlinePreview
        super.init()
    }

    required init?(coder: NSCoder) {
        writer = StudioSettingsWriter()
        catalog = StudioKeySetCatalog()
        showsInlinePreview = true
        super.init(coder: coder)
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        title = NSLocalizedString("Choose keys", comment: "Keyboard Studio key set title")
        view.accessibilityIdentifier = "studio.keyset"

        if showsInlinePreview {
            let preview = StudioKeyboardPreviewView(model: .current(idiom: traitCollection.userInterfaceIdiom), palette: palette)
            preview.setCaption(leading: NSLocalizedString("LIVE PREVIEW", comment: "Keyboard Studio preview caption"), trailing: nil)
            preview.accessibilityIdentifier = "studio.keyset.preview"
            // NP-UX-3: pinned so the key set being chosen is visible while the list scrolls.
            setStickyHeader(preview)
            self.preview = preview
        }

        let card = StudioCard(palette: palette, surface: .elevated, elevation: .flat)
        card.contentSpacing = StudioMetrics.Spacing.s
        choicesCard = card
        contentStack.addArrangedSubview(StudioSectionLabel(text: NSLocalizedString("KEY SETS", comment: "Keyboard Studio key set section"), palette: palette))
        contentStack.addArrangedSubview(card)
        renderChoices()
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        StudioPreviewContext.request(.numpad)
        refreshPreview()
        renderChoices()
    }

    private func select(_ choice: StudioKeySetCatalog.Choice) {
        guard writer.selectKeySet(choice, currentPack: .selected) else {
            let store = StoreViewController()
            store.source = "studio_key_set_\(choice.id.rawValue)"
            show(store, sender: self)
            return
        }
        Analytics.logEvent(name: "key_set_selected", attributes: ["source": "keyboard_studio", "state": choice.id.rawValue])
        refreshPreview()
        renderChoices()
    }

    private func refreshPreview() {
        // NP-UX-5: every choice on this screen changes the *numpad* key set. Following the active
        // page instead would preview QWERTY whenever the letters page is on, and each selection
        // would appear to do nothing. Same context this screen already broadcasts for the iPad dock.
        preview?.model = .current(idiom: traitCollection.userInterfaceIdiom, context: .numpad)
    }

    private func renderChoices() {
        guard let choicesCard else { return }
        choicesCard.removeAllArrangedSubviews()
        for choice in catalog.visibleChoices {
            let tile = StudioTileView(
                title: choice.title,
                subtitle: choice.description,
                leading: .symbol(symbol(for: choice.id)),
                isSelected: choice.isSelected(for: .selected),
                lockText: choice.isLocked ? NSLocalizedString("Pro", comment: "Locked Keyboard Studio tile") : nil,
                palette: palette
            )
            tile.accessibilityIdentifier = "studio.keyset.\(choice.id.rawValue)"
            tile.onTap = { [weak self] in self?.select(choice) }
            choicesCard.addArrangedSubview(tile)
        }
    }

    private func symbol(for id: StudioKeySetCatalog.Choice.ID) -> String {
        switch id {
        case .numbers: return "number.square"
        case .calculations: return "function"
        case .prices: return "dollarsign.circle"
        case .measurements: return "ruler"
        case .dateAndTime: return "calendar"
        case .symbols: return "textformat"
        case .programming: return "chevron.left.forwardslash.chevron.right"
        case .cooking: return "frying.pan"
        }
    }
}
