import UIKit

/// One QWERTY key. Styling approximates the system keyboard's light/dark key colors — the
/// exact values are re-measured against the native keyboard in the Phase-3 screenshot-diff
/// parity gate (plan §0.1) — and otherwise follows the numpad's own key language (`Cell`/
/// `Button`): flat theme-colored fills, a `Keyboard.hasRoundedCorners`-gated corner radius and
/// edge line (never an Android-style floating drop shadow), Dynamic-Type/iPad-scaled labels,
/// and the same press micro-interaction.
final class QwertyKeyButton: UIButton {

    let key: QwertyKey
    var onAccessibilityAlternate: ((String) -> Bool)?

    /// Special keys (shift, backspace, layer switches, globe, return) use the darker
    /// system-special-key fill; character keys and space use the plain key fill.
    private var isSpecialKey: Bool {
        switch key.kind {
        case .character, .space, .dateTimeToken, .snippet:
            return false
        case .shift, .backspace, .globe, .layerSwitch, .ret, .numpadFlip, .packSwitch,
             .dismissKeyboard:
            return true
        }
    }

    /// Highlighted (engaged) rendering for the shift key states.
    var showsEngaged = false {
        didSet { applyColors() }
    }

    private var showsCursorTracking = false {
        didSet { applyColors() }
    }

    init(key: QwertyKey) {
        self.key = key
        super.init(frame: .zero)
        layer.shadowOffset = CGSize(width: 0, height: 1)
        layer.shadowRadius = 0
        titleLabel?.adjustsFontSizeToFitWidth = true
        titleLabel?.minimumScaleFactor = 0.5
        applyColors()
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) is not supported") }

    // MARK: - Tracker touch forwarding (typing overhaul, workstream A)

    /// When set, every touch in this button's sequence is handed to the target (the
    /// hosting `QwertyKeyboardView`'s multitouch tracker pipeline) INSTEAD of
    /// `UIControl`'s own single-touch tracking: the view drives highlight/callout/commit
    /// from tracker actions and re-fires the registered UIControl targets itself via
    /// `sendActions`, so the page host observes identical callbacks. Gesture recognizers
    /// attached to the button (the alternates long-press) are unaffected — UIKit feeds
    /// recognizers independently of these responder overrides. A weak DIRECT reference
    /// (not the `next` responder chain), because a grid rebuild can remove this button
    /// mid-touch and a removed button's responder chain is gone exactly when the final
    /// `touchesCancelled` still needs delivering.
    weak var trackerTouchTarget: UIResponder?

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        if let target = trackerTouchTarget {
            target.touchesBegan(touches, with: event)
            return
        }
        super.touchesBegan(touches, with: event)
    }

    override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent?) {
        if let target = trackerTouchTarget {
            target.touchesMoved(touches, with: event)
            return
        }
        super.touchesMoved(touches, with: event)
    }

    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) {
        if let target = trackerTouchTarget {
            target.touchesEnded(touches, with: event)
            return
        }
        super.touchesEnded(touches, with: event)
    }

    override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent?) {
        if let target = trackerTouchTarget {
            target.touchesCancelled(touches, with: event)
            return
        }
        super.touchesCancelled(touches, with: event)
    }

    override var isHighlighted: Bool {
        didSet {
            applyColors()
            guard oldValue != isHighlighted else { return }
            applyKeyPressAnimation(pressed: isHighlighted)
        }
    }

    override func traitCollectionDidChange(_ previousTraitCollection: UITraitCollection?) {
        super.traitCollectionDidChange(previousTraitCollection)
        applyColors()
    }

    func setGlyph(_ systemName: String, pointSize: CGFloat = 18) {
        let config = UIImage.SymbolConfiguration(pointSize: pointSize * KeyMetrics.keyLabelFontScale, weight: .regular)
        setImage(UIImage(systemName: systemName, withConfiguration: config), for: .normal)
        setTitle(nil, for: .normal)
    }

    func setLabel(_ text: String, pointSize: CGFloat = 22) {
        setImage(nil, for: .normal)
        setTitle(text, for: .normal)
        titleLabel?.font = Self.scaledFont(size: pointSize)
        titleLabel?.adjustsFontForContentSizeCategory = true
    }

    func setCursorTrackingActive(_ active: Bool) {
        guard showsCursorTracking != active else { return }
        let update = {
            self.showsCursorTracking = active
            if active {
                self.setGlyph("arrow.left.and.right", pointSize: 16)
                self.accessibilityValue = NSLocalizedString(
                    "Cursor control active",
                    comment: "space key active cursor mode accessibility value"
                )
                self.accessibilityTraits.insert(.selected)
            } else {
                self.setLabel(NSLocalizedString("space", comment: "space bar label"),
                              pointSize: 16)
                self.accessibilityValue = nil
                self.accessibilityTraits.remove(.selected)
            }
        }
        guard !UIAccessibility.isReduceMotionEnabled else {
            update()
            return
        }
        UIView.transition(with: self,
                          duration: 0.12,
                          options: [.transitionCrossDissolve, .allowUserInteraction],
                          animations: update)
    }

    func setAlternateAccessibilityValues(_ values: [String]) {
        guard !values.isEmpty else {
            accessibilityCustomActions = nil
            return
        }
        accessibilityHint = NSLocalizedString(
            "Touch and hold, then slide to choose an alternate character",
            comment: "character key alternate gesture accessibility hint"
        )
        accessibilityCustomActions = values.map { value in
            UIAccessibilityCustomAction(
                name: String(
                    format: NSLocalizedString("Insert %@", comment: "alternate character action"),
                    value
                ),
                image: nil
            ) { [weak self] _ in
                self?.onAccessibilityAlternate?(value) ?? false
            }
        }
    }

    /// Dynamic-Type-scaled, iPad-enlarged system font — the same treatment `Cell` gives every
    /// numpad key label (`KeyMetrics.scaledFont` + `adjustsFontForContentSizeCategory`), so key
    /// caps grow with the user's text size and idiom exactly like the numpad's do.
    private static func scaledFont(size: CGFloat) -> UIFont {
        let base = UIFont.systemFont(ofSize: size, weight: .regular)
        return KeyMetrics.scaledFont(UIFontMetrics(forTextStyle: .callout).scaledFont(for: base))
    }

    /// Theme-aware colors: white/black resolve to the system-parity palettes (§0.1); other
    /// themes tint keys with their color, matching the numpad's explicit-theme semantics
    /// (`selectedOrAutomatic` handles the automatic-dark-mode mapping — hence the
    /// `traitCollectionDidChange` re-apply above). Corner radius and the subtle edge line are
    /// gated on `Keyboard.hasRoundedCorners` exactly as `Cell.configure` gates them: flat,
    /// square keys by default, or a rounded keycap with a thin theme-tinted bottom edge (never
    /// an opaque black drop shadow) when the user opts in.
    private func applyColors() {
        let palette = QwertyThemePalette.palette(for: KeyboardTheme.selectedOrAutomatic)
        layer.cornerRadius = Keyboard.hasRoundedCorners ? KeyMetrics.cornerRadius : 0
        layer.shadowOpacity = Keyboard.hasRoundedCorners ? 1 : 0
        layer.shadowColor = palette.background.withAlphaComponent(0.5).cgColor
        if showsEngaged || showsCursorTracking {
            backgroundColor = .white
            tintColor = .black
            setTitleColor(.black, for: .normal)
        } else {
            var fill = isSpecialKey ? palette.specialFill : palette.plainFill
            if isHighlighted { fill = isSpecialKey ? palette.plainFill : palette.specialFill }
            backgroundColor = fill
            tintColor = palette.text
            setTitleColor(palette.text, for: .normal)
        }
    }

    /// Subtle press-down scale/brightness dip + spring release, ported verbatim from the
    /// numpad's own `Button.applyKeyPressAnimation` so both pages feel identical under a
    /// finger. `transform`/`alpha` only — never touches `frame`/`bounds`. Gated on
    /// `FeatureFlags.isKeyPressAnimationActive` and skipped under Reduce Motion, in which case
    /// the instant highlight-color swap above is the whole effect, exactly like the numpad.
    private func applyKeyPressAnimation(pressed: Bool) {
        guard FeatureFlags.isKeyPressAnimationActive, !UIAccessibility.isReduceMotionEnabled else {
            transform = .identity
            alpha = 1
            return
        }
        if pressed {
            UIView.animate(withDuration: 0.05, delay: 0, options: [.beginFromCurrentState, .allowUserInteraction, .curveEaseOut], animations: {
                self.transform = CGAffineTransform(scaleX: 0.94, y: 0.94)
                self.alpha = 0.88
            })
        } else {
            UIView.animate(withDuration: 0.1, delay: 0, usingSpringWithDamping: 0.55, initialSpringVelocity: 0.6, options: [.beginFromCurrentState, .allowUserInteraction], animations: {
                self.transform = .identity
                self.alpha = 1
            })
        }
    }
}
