//
//  OnboardingKeyboardMockView.swift
//  NumPad
//
//  A DISPLAY-ONLY visual replica of the real keyboard, used throughout onboarding. It renders key
//  *presses* as choreography (driven by whoever owns it — see OnboardingWowViewController's
//  scenario montage) but accepts no touches of its own: users haven't enabled/agreed to the
//  keyboard yet at this point in the flow, so a playable replica would both overpromise and
//  front-run consent (docs/plans/2026-07-16-onboarding-spectacle-plan.md §3 step 1).
//
//  Mock-accuracy rule (plan §2): every keyboard rendered during onboarding is generated from the
//  same pure data the real keyboard uses. `OnboardingMockLayout` is that pure, unit-tested row
//  model — pack row (labels straight from the shared `PackKeys.symbols(for:)`, never hand-listed),
//  then the 3 digit rows with their default slot-key column, then the fixed bottom row — mirroring
//  `Item.all(type:includeSwitchKey:returnKeyTitle:)` exactly. `Item.swift` itself lives only in the
//  Keyboard target and can't be imported here, so this is a structural re-derivation from the
//  shared pieces PackKeys/CustomKeys/KeyGlyph/KeyboardType actually expose to the app target (see
//  NumPadTests/OnboardingMockLayoutTests.swift for the coverage that keeps it honest).
//

import UIKit

// MARK: - Pure row model (unit-tested; see NumPadTests/OnboardingMockLayoutTests.swift)

/// The keyboard's row structure, expressed purely in terms of key labels and semantic kinds — no
/// UIKit. `@testable import NumPad` gives the test target direct access despite this file living
/// in the app target.
struct OnboardingMockLayout: Equatable {

    /// Semantic role of a key, so the view can style it like the real keyboard (light keys for
    /// digits/slots/pack symbols, darker function keys) without re-deriving that from the label.
    enum KeyKind: Equatable {
        case digit
        case slot
        case function
        case pack
    }

    struct Key: Equatable {
        let label: String
        let kind: KeyKind
    }

    /// Row 0: the active pack's symbol row, or `nil` when there isn't one (`.default`, or any pack
    /// with an empty row).
    let packRow: [Key]?
    /// The 3 digit rows, each `[1-9 digit, 1-9 digit, 1-9 digit, slot key]` — mirrors
    /// `Item.all()`'s `zip(numbers(), characters())` pairing exactly.
    let numberRows: [[Key]]
    /// `packSwitch · globe · 0 · backspace · return` — mirrors `Item.all(includeSwitchKey: true)`'s
    /// bottom row exactly (onboarding always shows the globe key, unlike the live keyboard which
    /// only gets one when iOS says another keyboard is installed).
    let bottomRow: [Key]

    /// SF Symbol name backing the mock's globe key. The real keyboard's globe key uses a bundled
    /// "globe" asset with an SF Symbol fallback (see Cell.swift); this mock only needs the symbol.
    static let globeLabel = "globe"
    /// SF Symbol name backing the mock's backspace key (the real keyboard uses a bundled "back"
    /// asset not visible to the app target — this is the closest system equivalent).
    static let backspaceLabel = "delete.left"
    /// Mirrors `Keyboard/Libraries/Extensions.swift`'s `.enter` — that file compiles only into the
    /// Keyboard target, so the exact same localized string is re-declared here rather than shared.
    static let returnLabel = NSLocalizedString("Enter", comment: "Onboarding keyboard mock's default return-key label")

    /// Math pack's operator row, mirrored from `Item.pack(type:)`'s private `.math` case (Keyboard-
    /// target-only, so not importable here). `PackKeys` doesn't cover Math — the real row is a
    /// small hand-authored literal there too — so keep these two lists in sync if that row changes.
    private static let mathSymbols = ["+", "-", "*", "/", "=", "%", "#", "$", "(", ")"]

    /// Builds the row model for `pack` (`nil` behaves like `.default` — no pack row).
    static func build(pack: KeyboardType?) -> OnboardingMockLayout {
        let digitRows: [[String]] = [["1", "2", "3"], ["4", "5", "6"], ["7", "8", "9"]]
        let slotLabels = CustomKeys.defaultSlots.map(CustomKeys.displayName(for:))
        let numberRows: [[Key]] = zip(digitRows, slotLabels).map { digits, slot in
            digits.map { Key(label: $0, kind: .digit) } + [Key(label: slot, kind: .slot)]
        }

        let bottomRow: [Key] = [
            Key(label: KeyGlyph.packSwitch, kind: .function),
            Key(label: globeLabel, kind: .function),
            Key(label: "0", kind: .digit),
            Key(label: backspaceLabel, kind: .function),
            Key(label: returnLabel, kind: .function)
        ]

        return OnboardingMockLayout(packRow: packRowKeys(for: pack), numberRows: numberRows, bottomRow: bottomRow)
    }

    private static func packRowKeys(for pack: KeyboardType?) -> [Key]? {
        guard let pack = pack, pack != .default else { return nil }
        let symbols: [String]
        switch pack {
        case .math, .math2:
            symbols = mathSymbols
        case .datetime:
            // Date & Time isn't a simple symbol row (PackKeys returns [] for it) — its real keys
            // carry short token labels (Date/Time/D+T/…), same source the real keyboard renders.
            symbols = DateTimeTokens.ordered.map { $0.label }
        default:
            symbols = PackKeys.symbols(for: pack)
        }
        guard !symbols.isEmpty else { return nil }
        return symbols.map { Key(label: $0, kind: .pack) }
    }
}

// MARK: - View

final class OnboardingKeyboardMockView: UIView {
    private static let keySpacing: CGFloat = 4
    private static let keyRowHeight: CGFloat = 40

    private let packRowContainer = UIView()
    private let packRowStack = UIStackView()
    private var packRowHeightConstraint: NSLayoutConstraint!
    private let numberRowsStack = UIStackView()
    private let bottomRowStack = UIStackView()

    /// Every currently-rendered key, keyed by its model label — lets `pressKey(withLabel:)` find
    /// its target in O(1) regardless of which row (or which pack row swap) it lives in.
    private var keyViewsByLabel: [String: MockKeyView] = [:]
    /// Labels currently occupying the pack row, so a pack swap can prune exactly those entries out
    /// of `keyViewsByLabel` before repopulating it (the 3 digit rows + bottom row never change).
    private var currentPackLabels: [String] = []

    /// Set by `overrideTheme(_:)`. `nil` (the default) means "follow the persisted/automatic
    /// theme" — every color computation below reads `effectiveTheme`, never
    /// `KeyboardTheme.selectedOrAutomatic` directly, so a non-nil override transparently wins.
    private var themeOverride: KeyboardTheme?
    private var effectiveTheme: KeyboardTheme { themeOverride ?? KeyboardTheme.selectedOrAutomatic }

    override init(frame: CGRect) {
        super.init(frame: frame)
        // DISPLAY-ONLY: this view narrates, it never responds. Belt-and-suspenders with the
        // individual key views also being non-interactive below.
        isUserInteractionEnabled = false
        buildLayout()
        rebuildStaticRows()
        applyPackRow(nil, animated: false)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    // MARK: Public API

    /// Morphs the pack row to `type`'s symbols (or collapses it for `nil`/`.default`). Animated
    /// unless Reduce Motion is on, in which case the swap is instant.
    func setPack(_ type: KeyboardType?) {
        applyPackRow(OnboardingMockLayout.build(pack: type).packRow, animated: true)
    }

    /// Flashes the key labeled `label` (a quick key-down/up pulse), if one is currently rendered.
    /// Silently does nothing for an unknown label — choreography that presses a pack symbol before
    /// its pack row has been set up is a caller bug, not something this view should crash on.
    func pressKey(withLabel label: String) {
        keyViewsByLabel[label]?.flash()
    }

    /// Re-renders key/background colors using `theme` instead of the persisted selection — used to
    /// preview a tapped-but-not-applied swatch. `nil` reverts to following
    /// `KeyboardTheme.selectedOrAutomatic` again. Animated as a quick crossfade unless Reduce
    /// Motion is on, in which case the swap is instant.
    func overrideTheme(_ theme: KeyboardTheme?) {
        themeOverride = theme
        applyThemeColors(animated: true)
    }

    /// Re-renders just the pack row's colors — call after `UserPrefs.highContrastPackRow` changes
    /// elsewhere (e.g. the LOOK step's toggle) so an already-rendered pack row picks up the new
    /// styling without a full pack swap. No-op when no pack row is currently showing.
    func refreshPackRowStyling() {
        let (fill, text) = Self.effectiveColors(for: .pack, theme: effectiveTheme, highContrastEnabled: UserPrefs.highContrastPackRow)
        for label in currentPackLabels {
            keyViewsByLabel[label]?.applyColors(fill: fill, textColor: text)
        }
    }

    /// Resets to a clean baseline. Safe to call repeatedly.
    func startAnimating() {
        resetKeyHighlights()
    }

    /// Cancels any in-flight key flashes so nothing keeps visually pulsing once the owning step is
    /// swapped off-screen (the choreography *driving* calls to `pressKey`/`setPack` lives in the
    /// caller — see OnboardingWowViewController — and is expected to stop scheduling before or
    /// alongside this call).
    func stopAnimating() {
        resetKeyHighlights()
    }

    private func resetKeyHighlights() {
        keyViewsByLabel.values.forEach { $0.cancelFlash() }
    }

    // MARK: Layout construction

    private func buildLayout() {
        let theme = effectiveTheme
        backgroundColor = Self.panelColor(for: theme)
        layer.cornerRadius = 16
        clipsToBounds = true

        packRowContainer.translatesAutoresizingMaskIntoConstraints = false
        packRowStack.axis = .horizontal
        packRowStack.spacing = Self.keySpacing
        packRowStack.distribution = .fillEqually
        packRowStack.translatesAutoresizingMaskIntoConstraints = false
        packRowContainer.addSubview(packRowStack)
        NSLayoutConstraint.activate([
            packRowStack.leadingAnchor.constraint(equalTo: packRowContainer.leadingAnchor),
            packRowStack.trailingAnchor.constraint(equalTo: packRowContainer.trailingAnchor),
            packRowStack.topAnchor.constraint(equalTo: packRowContainer.topAnchor),
            packRowStack.bottomAnchor.constraint(equalTo: packRowContainer.bottomAnchor)
        ])
        // The pack-row slot ALWAYS occupies its full height — packless states just render it
        // transparent. Collapsing it to 0 made the whole mock (and everything laid out around it)
        // jump by a row's height every time a scenario swapped between a pack and the bare numpad
        // (2.0.1 device pass: "don't move the content when the keyboard pack is displayed").
        packRowHeightConstraint = packRowContainer.heightAnchor.constraint(equalToConstant: Self.keyRowHeight)
        packRowHeightConstraint.isActive = true

        numberRowsStack.axis = .vertical
        numberRowsStack.spacing = Self.keySpacing
        numberRowsStack.distribution = .fillEqually
        numberRowsStack.translatesAutoresizingMaskIntoConstraints = false

        bottomRowStack.axis = .horizontal
        bottomRowStack.spacing = Self.keySpacing
        bottomRowStack.distribution = .fillEqually
        bottomRowStack.translatesAutoresizingMaskIntoConstraints = false

        let outer = UIStackView(arrangedSubviews: [packRowContainer, numberRowsStack, bottomRowStack])
        outer.axis = .vertical
        outer.spacing = Self.keySpacing
        outer.translatesAutoresizingMaskIntoConstraints = false
        addSubview(outer)

        NSLayoutConstraint.activate([
            outer.leadingAnchor.constraint(equalTo: leadingAnchor, constant: Self.keySpacing),
            outer.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -Self.keySpacing),
            outer.topAnchor.constraint(equalTo: topAnchor, constant: Self.keySpacing),
            outer.bottomAnchor.constraint(equalTo: bottomAnchor, constant: -Self.keySpacing),
            numberRowsStack.heightAnchor.constraint(equalToConstant: Self.keyRowHeight * 3 + Self.keySpacing * 2),
            bottomRowStack.heightAnchor.constraint(equalToConstant: Self.keyRowHeight)
        ])
    }

    /// Builds the 3 digit rows + bottom row once — they never change across a pack swap (only the
    /// pack row, row 0, does). Rendered straight from `OnboardingMockLayout`, per the mock-accuracy
    /// rule — this view has no hand-typed key labels of its own.
    private func rebuildStaticRows() {
        let layout = OnboardingMockLayout.build(pack: nil)
        let theme = effectiveTheme

        for row in layout.numberRows {
            let rowStack = UIStackView()
            rowStack.axis = .horizontal
            rowStack.spacing = Self.keySpacing
            rowStack.distribution = .fillEqually
            for key in row {
                rowStack.addArrangedSubview(makeKeyView(for: key, theme: theme))
            }
            numberRowsStack.addArrangedSubview(rowStack)
        }

        for key in layout.bottomRow {
            bottomRowStack.addArrangedSubview(makeKeyView(for: key, theme: theme))
        }
    }

    /// Replaces the pack row's key views and animates its height/opacity. Key views are created and
    /// registered into `keyViewsByLabel` *synchronously* (not inside an animation completion block)
    /// so a `pressKey` call immediately after `setPack` always finds its target, even while the
    /// visual fade-in is still in flight.
    private func applyPackRow(_ keys: [OnboardingMockLayout.Key]?, animated: Bool) {
        let theme = effectiveTheme

        currentPackLabels.forEach { keyViewsByLabel.removeValue(forKey: $0) }
        packRowStack.arrangedSubviews.forEach { view in
            packRowStack.removeArrangedSubview(view)
            view.removeFromSuperview()
        }
        currentPackLabels = keys?.map { $0.label } ?? []
        for key in keys ?? [] {
            packRowStack.addArrangedSubview(makeKeyView(for: key, theme: theme))
        }

        // Fade only — the slot's height is fixed (see buildLayout), so pack swaps never reflow
        // the layout around the mock.
        let targetAlpha: CGFloat = (keys?.isEmpty ?? true) ? 0 : 1

        guard animated, !UIAccessibility.isReduceMotionEnabled else {
            packRowContainer.alpha = targetAlpha
            return
        }

        if targetAlpha == 1 { packRowContainer.alpha = 0 }
        UIView.animate(withDuration: 0.28) {
            self.packRowContainer.alpha = targetAlpha
        }
    }

    private func makeKeyView(for key: OnboardingMockLayout.Key, theme: KeyboardTheme) -> MockKeyView {
        let keyView = MockKeyView()
        let (fill, text) = Self.effectiveColors(for: key.kind, theme: theme, highContrastEnabled: UserPrefs.highContrastPackRow)
        keyView.configure(key: key, iconName: Self.iconName(for: key), fill: fill, textColor: text)
        keyViewsByLabel[key.label] = keyView
        return keyView
    }

    /// Re-colors every currently-rendered key (and the panel background) for `effectiveTheme`.
    /// Used by `overrideTheme(_:)` — a crossfade of the whole view's contents unless Reduce Motion
    /// is on, in which case the swap is instant.
    private func applyThemeColors(animated: Bool) {
        let theme = effectiveTheme
        let highContrastEnabled = UserPrefs.highContrastPackRow

        let staticLayout = OnboardingMockLayout.build(pack: nil)
        let staticKeys = staticLayout.numberRows.flatMap { $0 } + staticLayout.bottomRow

        let apply = {
            self.backgroundColor = Self.panelColor(for: theme)
            for key in staticKeys {
                guard let keyView = self.keyViewsByLabel[key.label] else { continue }
                let (fill, text) = Self.effectiveColors(for: key.kind, theme: theme, highContrastEnabled: highContrastEnabled)
                keyView.applyColors(fill: fill, textColor: text)
            }
            let (packFill, packText) = Self.effectiveColors(for: .pack, theme: theme, highContrastEnabled: highContrastEnabled)
            for label in self.currentPackLabels {
                self.keyViewsByLabel[label]?.applyColors(fill: packFill, textColor: packText)
            }
        }

        guard animated, !UIAccessibility.isReduceMotionEnabled else {
            apply()
            return
        }
        UIView.transition(with: self, duration: 0.25, options: [.transitionCrossDissolve, .curveEaseOut], animations: apply)
    }

    private static func iconName(for key: OnboardingMockLayout.Key) -> String? {
        guard key.kind == .function else { return nil }
        let iconLabels: Set<String> = [KeyGlyph.packSwitch, OnboardingMockLayout.globeLabel, OnboardingMockLayout.backspaceLabel]
        return iconLabels.contains(key.label) ? key.label : nil
    }

    // MARK: Theming (mirrors KeyboardPreviewView's light/dark heuristic; kept self-contained here
    // since that file's helpers are file-private)

    private static func colors(for kind: OnboardingMockLayout.KeyKind, theme: KeyboardTheme) -> (fill: UIColor, text: UIColor) {
        let base = theme.color
        let isLight = isLightColor(base)
        let text: UIColor = theme == .black ? .white : (isLight ? .black : .white)
        switch kind {
        case .function:
            let fill = theme == .black ? UIColor(white: 0.22, alpha: 1) : darkened(base, 0.18)
            return (fill, text)
        case .slot:
            let fill = theme == .black ? UIColor(white: 0.30, alpha: 1) : darkened(base, 0.08)
            return (fill, text)
        case .digit, .pack:
            let fill = theme == .black ? UIColor(white: 0.36, alpha: 1) : base
            return (fill, text)
        }
    }

    /// Layers the "High-contrast pack row" preference on top of `colors(for:theme:)`, mirroring
    /// `Cell.effectiveScheme` (Keyboard/Views/Cell.swift) — that file lives only in the Keyboard
    /// target and can't be imported here, so the same accent-background/white-text override is
    /// re-derived by hand. Only `.pack` (row-0 pack-row) keys are affected, matching the real
    /// keyboard's `isPackRow` condition exactly.
    private static func effectiveColors(for kind: OnboardingMockLayout.KeyKind, theme: KeyboardTheme, highContrastEnabled: Bool) -> (fill: UIColor, text: UIColor) {
        guard kind == .pack, highContrastEnabled else { return colors(for: kind, theme: theme) }
        return (UIColor.primary, .white)
    }

    private static func panelColor(for theme: KeyboardTheme) -> UIColor {
        let isLight = isLightColor(theme.color)
        return theme == .black ? UIColor(white: 0.15, alpha: 1) : (isLight ? darkened(theme.color, 0.08) : lightened(theme.color, 0.12))
    }

    private static func isLightColor(_ color: UIColor) -> Bool {
        let (r, g, b, _) = rgba(color)
        return (0.299 * r + 0.587 * g + 0.114 * b) > 0.6
    }

    private static func darkened(_ color: UIColor, _ amount: CGFloat) -> UIColor {
        let (r, g, b, a) = rgba(color)
        return UIColor(red: max(0, r - amount), green: max(0, g - amount), blue: max(0, b - amount), alpha: a)
    }

    private static func lightened(_ color: UIColor, _ amount: CGFloat) -> UIColor {
        let (r, g, b, a) = rgba(color)
        return UIColor(red: min(1, r + amount), green: min(1, g + amount), blue: min(1, b + amount), alpha: a)
    }

    /// RGBA components that also work for grayscale colors like `.white`/`.black` (plain `getRed`
    /// fails for non-RGB colorspaces).
    private static func rgba(_ color: UIColor) -> (r: CGFloat, g: CGFloat, b: CGFloat, a: CGFloat) {
        var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
        if color.getRed(&r, green: &g, blue: &b, alpha: &a) {
            return (r, g, b, a)
        }
        var white: CGFloat = 0, alpha: CGFloat = 0
        if color.getWhite(&white, alpha: &alpha) {
            return (white, white, white, alpha)
        }
        return (0, 0, 0, 1)
    }
}

// MARK: - Single key cell

/// A single non-interactive key. Decorative — its content is fully described by the scenario
/// narration around it, so it stays out of the accessibility tree rather than forcing VoiceOver
/// users to swipe through a dozen meaningless key labels per scenario change.
private final class MockKeyView: UIView {
    private let label = UILabel()
    private let iconView = UIImageView()
    private var normalBackground: UIColor = .clear

    override init(frame: CGRect) {
        super.init(frame: frame)
        isUserInteractionEnabled = false
        isAccessibilityElement = false
        layer.cornerRadius = 6
        clipsToBounds = true

        label.textAlignment = .center
        label.adjustsFontSizeToFitWidth = true
        label.minimumScaleFactor = 0.5
        label.font = .systemFont(ofSize: 15, weight: .regular)
        label.translatesAutoresizingMaskIntoConstraints = false

        iconView.contentMode = .scaleAspectFit
        iconView.translatesAutoresizingMaskIntoConstraints = false

        addSubview(label)
        addSubview(iconView)
        NSLayoutConstraint.activate([
            label.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 2),
            label.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -2),
            label.centerYAnchor.constraint(equalTo: centerYAnchor),

            iconView.centerXAnchor.constraint(equalTo: centerXAnchor),
            iconView.centerYAnchor.constraint(equalTo: centerYAnchor),
            iconView.widthAnchor.constraint(equalToConstant: 18),
            iconView.heightAnchor.constraint(equalToConstant: 18)
        ])
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    func configure(key: OnboardingMockLayout.Key, iconName: String?, fill: UIColor, textColor: UIColor) {
        normalBackground = fill
        backgroundColor = fill
        if let iconName = iconName, let image = UIImage(systemName: iconName) {
            iconView.image = image
            iconView.tintColor = textColor
            iconView.isHidden = false
            label.isHidden = true
        } else {
            label.text = key.label
            label.textColor = textColor
            label.isHidden = false
            iconView.isHidden = true
        }
    }

    /// Quick key-down/up pulse. Self-contained (no external timer bookkeeping needed) — a stray
    /// flash on a view whose owner has already moved on is harmless, but `cancelFlash()` lets the
    /// container hard-stop it anyway when a step is torn down mid-animation.
    func flash() {
        layer.removeAllAnimations()
        UIView.animate(withDuration: 0.09, animations: {
            self.backgroundColor = UIColor.primary.withAlphaComponent(0.55)
            self.transform = CGAffineTransform(scaleX: 0.92, y: 0.92)
        }, completion: { _ in
            UIView.animate(withDuration: 0.15) {
                self.backgroundColor = self.normalBackground
                self.transform = .identity
            }
        })
    }

    func cancelFlash() {
        layer.removeAllAnimations()
        backgroundColor = normalBackground
        transform = .identity
    }

    /// Re-colors this key in place — background + text/icon tint only, content untouched. Used for
    /// theme-override crossfades and high-contrast pack-row re-styling, neither of which changes a
    /// key's label/icon.
    func applyColors(fill: UIColor, textColor: UIColor) {
        normalBackground = fill
        backgroundColor = fill
        label.textColor = textColor
        iconView.tintColor = textColor
    }
}
