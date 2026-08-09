//
//  SizeAndFeelStudioViewController.swift
//  NumPad
//

import UIKit

final class SizeAndFeelStudioViewController: StudioScreenViewController {
    private let writer: StudioSettingsWriter
    private let storedHeight: () -> KeyboardHeightPreset
    private let kioskEntitled: () -> Bool
    private let heightChoices: [KeyboardHeightPreset]?
    private let showsInlinePreview: Bool
    /// Exposed for regression tests, matching `KeyboardStudioViewController.preview`.
    private(set) var preview: StudioKeyboardPreviewView?
    /// NP-UX-6a: the three everyday heights are a single row of buttons — no descriptions, no
    /// icons — so the FEEL section below is reachable without scrolling.
    private var heightControl: StudioSegmentedControl?
    private var heightSegmentPresets: [KeyboardHeightPreset] = []
    /// Presets that stay as their own control rather than joining the button row: today only the
    /// iPad-only Kiosk height, which carries a Pro lock a segment cannot express.
    private var extraHeightTiles: [KeyboardHeightPreset: StudioTileView] = [:]
    private var widthTiles: [NumpadWidthSize: StudioTileView] = [:]

    init(
        writer: StudioSettingsWriter = StudioSettingsWriter(),
        storedHeight: @escaping () -> KeyboardHeightPreset = { KeyboardHeightPreset.selected },
        kioskEntitled: @escaping () -> Bool = { Monetization.isKioskHeightEntitled },
        heightChoices: [KeyboardHeightPreset]? = nil,
        showsInlinePreview: Bool = true
    ) {
        self.writer = writer
        self.storedHeight = storedHeight
        self.kioskEntitled = kioskEntitled
        self.heightChoices = heightChoices
        self.showsInlinePreview = showsInlinePreview
        super.init()
    }

    required init?(coder: NSCoder) {
        writer = StudioSettingsWriter()
        storedHeight = { KeyboardHeightPreset.selected }
        kioskEntitled = { Monetization.isKioskHeightEntitled }
        heightChoices = nil
        showsInlinePreview = true
        super.init(coder: coder)
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        title = NSLocalizedString("Size & feel", comment: "Keyboard Studio size title")
        view.accessibilityIdentifier = "studio.size-feel"

        if showsInlinePreview {
            let preview = StudioKeyboardPreviewView(model: .current(idiom: traitCollection.userInterfaceIdiom), palette: palette)
            preview.setCaption(leading: NSLocalizedString("LIVE PREVIEW", comment: "Keyboard Studio preview caption"), trailing: nil)
            preview.accessibilityIdentifier = "studio.size-feel.preview"
            // NP-UX-3: pinned so height and number-order changes stay visible while the FEEL
            // section below is used.
            setStickyHeader(preview)
            self.preview = preview
        }

        if traitCollection.userInterfaceIdiom == .pad { addWidthChoices() }
        addHeightChoices()
        addSection(title: NSLocalizedString("FEEL", comment: "Keyboard Studio size section"), rows: [
            toggleRow("Calculator number order", "Show 7, 8, 9 at the top", "arrow.up.arrow.down", isOn: Keyboard.isReversedMode) { [weak self] in
                self?.writer.setReversedMode($0)
                self?.refreshPreview()
                // NP-UX-6b: this setting moves the digits rather than restyling them, which is easy
                // to miss in a small preview. Light them up, then let it fade.
                self?.flashDigitKeys()
            },
            toggleRow("Vibration", "Feel a light tap when you press a key", "waveform", isOn: UserPrefs.hapticsEnabled) { [weak self] in
                self?.writer.setHapticsEnabled($0)
                self?.refreshPreview()
            },
            toggleRow("Key sounds", "Play a click when you press a key", "speaker.wave.2", isOn: UserPrefs.soundEnabled) { [weak self] in
                self?.writer.setSoundEnabled($0)
                self?.refreshPreview()
            },
            // NP-UX-6c: the old subtitle said "side keys", which is not what the toggle does — it
            // enables a drag across the number pad's space bar. Copy accepted by Maestro 2026-08-09.
            toggleRow("Cursor controls", "Drag across the number pad's space bar to move the caret left or right.", "arrow.left.and.right", isOn: UserPrefs.cursorControls) { [weak self] in
                self?.writer.setCursorControlsEnabled($0)
                self?.refreshPreview()
            }
        ])
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        StudioPreviewContext.request(.numpad)
        refreshPreview()
        refreshWidthSelection()
        refreshHeightSelection()
    }

    private func addWidthChoices() {
        let section = UIStackView()
        section.axis = .vertical
        section.spacing = StudioMetrics.Spacing.s
        section.addArrangedSubview(StudioSectionLabel(
            text: NSLocalizedString("NUMPAD WIDTH", comment: "Keyboard Studio numpad width section"),
            palette: palette
        ))
        let card = StudioCard(palette: palette, surface: .elevated, elevation: .flat)
        card.contentSpacing = StudioMetrics.Spacing.s
        for width in NumpadWidthSize.allCases {
            let percentage = String(format: "%.0f%%", width.fraction * 100)
            let tile = StudioTileView(
                title: width.studioDisplayName,
                subtitle: percentage,
                leading: .numpadWidthSample(width.studioSampleFraction),
                isSelected: false,
                palette: palette
            )
            tile.accessibilityIdentifier = "studio.size-feel.width.\(width.rawValue)"
            tile.accessibilityValue = percentage
            tile.onTap = { [weak self] in self?.select(width) }
            widthTiles[width] = tile
            card.addArrangedSubview(tile)
        }
        section.addArrangedSubview(card)
        contentStack.addArrangedSubview(section)
        refreshWidthSelection()
    }

    private func addHeightChoices() {
        let section = UIStackView()
        section.axis = .vertical
        section.spacing = StudioMetrics.Spacing.s
        section.addArrangedSubview(StudioSectionLabel(text: NSLocalizedString("KEY HEIGHT", comment: "Keyboard Studio height section"), palette: palette))
        let card = StudioCard(palette: palette, surface: .elevated, elevation: .flat)
        card.contentSpacing = StudioMetrics.Spacing.s
        let presets = heightChoices ?? ([.small, .regular, .tall] + (traitCollection.userInterfaceIdiom == .pad ? [.kiosk] : []))

        heightSegmentPresets = presets.filter { $0 != .kiosk }
        if !heightSegmentPresets.isEmpty {
            let control = StudioSegmentedControl(
                titles: heightSegmentPresets.map(\.name),
                selectedIndex: nil,
                palette: palette
            )
            control.accessibilityIdentifier = "studio.size-feel.height"
            control.segmentIdentifiers = heightSegmentPresets.map { "studio.size-feel.height.\($0.rawValue)" }
            control.onSelectionChange = { [weak self] index in
                guard let self, self.heightSegmentPresets.indices.contains(index) else { return }
                self.select(self.heightSegmentPresets[index])
            }
            heightControl = control
            card.addArrangedSubview(control)
        }

        // Kiosk keeps its own tile: it is the one height that can be locked, and a Pro badge has
        // nowhere to live inside a segment. Still no description or icon, per NP-UX-6a.
        for preset in presets where preset == .kiosk {
            let locked = !kioskEntitled()
            let tile = StudioTileView(
                title: preset.name,
                subtitle: nil,
                leading: .none,
                isSelected: false,
                lockText: locked ? NSLocalizedString("Pro", comment: "Locked Kiosk height") : nil,
                palette: palette
            )
            tile.accessibilityIdentifier = "studio.size-feel.height.\(preset.rawValue)"
            tile.onTap = { [weak self] in self?.select(preset) }
            extraHeightTiles[preset] = tile
            card.addArrangedSubview(tile)
        }

        section.addArrangedSubview(card)
        contentStack.addArrangedSubview(section)
        refreshHeightSelection()
    }

    private func select(_ preset: KeyboardHeightPreset) {
        guard preset != .kiosk || kioskEntitled() else {
            let store = StoreViewController()
            store.source = "studio_size_feel_kiosk"
            show(store, sender: self)
            return
        }
        writer.setHeight(preset)
        Analytics.logEvent(name: "keyboard_height", attributes: ["source": "keyboard_studio", "state": preset.rawValue])
        refreshPreview()
        refreshHeightSelection()
    }

    private func select(_ width: NumpadWidthSize) {
        StudioPreviewContext.request(.numpad)
        writer.setNumpadWidthSize(width)
        Analytics.logEvent(name: "numpad_width_changed", attributes: ["value": width.rawValue])
        refreshPreview()
        refreshWidthSelection()
    }

    private func toggleRow(_ title: String, _ subtitle: String, _ symbol: String, isOn: Bool, action: @escaping (Bool) -> Void) -> StudioRowView {
        let row = StudioRowView(title: NSLocalizedString(title, comment: "Keyboard Studio feel setting"), subtitle: NSLocalizedString(subtitle, comment: "Keyboard Studio feel setting description"), symbolName: symbol, accessory: .toggle(isOn: isOn, onChange: action), palette: palette)
        row.accessibilityIdentifier = "studio.size-feel.\(title.lowercased().replacingOccurrences(of: " ", with: "-"))"
        return row
    }

    private func refreshPreview() {
        // NP-UX-5: calculator number order is a numpad-only rearrangement, so this screen pins the
        // preview to the numpad rather than following the active page.
        preview?.model = .current(idiom: traitCollection.userInterfaceIdiom, context: .numpad)
    }

    /// Lights the 1-9 digit keys. The zero row and peripheral keys keep their place when the order
    /// flips, so highlighting them would point at the wrong thing.
    private func flashDigitKeys() {
        preview?.flashKeys { caption in
            caption.previewText.count == 1
                && ("1"..."9").contains(caption.previewText)
        }
    }

    private func refreshHeightSelection() {
        let entitlement = kioskEntitled()
        let effectivePreset = KeyboardHeightPreset.effective(
            stored: storedHeight(),
            kioskEntitled: entitlement
        )
        // Assigning `selectedIndex` does not invoke `onSelectionChange` — that fires only on a real
        // tap — so this cannot loop back into `select(_:)`.
        heightControl?.selectedIndex = heightSegmentPresets.firstIndex(of: effectivePreset)
        for (preset, tile) in extraHeightTiles {
            tile.isSelected = preset == effectivePreset
            tile.lockText = preset == .kiosk && !entitlement
                ? NSLocalizedString("Pro", comment: "Locked Kiosk height")
                : nil
        }
    }

    private func refreshWidthSelection() {
        let selected = UserPrefs.numpadWidthSize
        for (width, tile) in widthTiles {
            tile.isSelected = width == selected
            tile.accessibilityValue = String(format: "%.0f%%", width.fraction * 100)
        }
    }
}
