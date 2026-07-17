//
//  OnboardingLookViewController.swift
//  NumPad
//
//  Step 3 of onboarding ("YOUR LOOK", docs/plans/2026-07-16-onboarding-spectacle-plan.md §3): a
//  curated theme picker so users personalize their keyboard's look before ever typing with it.
//  Free themes apply immediately using the exact persistence `ThemeViewController` uses
//  (`KeyboardTheme.selected` + `SettingsSync.post()`); premium themes never lock-ambush the user
//  here — tapping one just previews the selection ring with an inline "Included with Pro" note.
//  Also surfaces the new high-contrast pack row option (`UserPrefs.highContrastPackRow`).
//

import UIKit

final class OnboardingLookViewController: UIViewController {
    var onContinue: (() -> Void)?

    /// Curated swatch order: the factory default first (pre-selected on a fresh install, so
    /// "Continue" never requires a choice), a dark theme, several visually distinct free themes,
    /// then a couple of flagship premium themes (badged, never locked-ambushed). This ORDER is
    /// static curation only — `previewedTheme` (seeded from `KeyboardTheme.selected`), not this
    /// list, decides which swatch actually shows the selection ring.
    private static let curatedThemes: [KeyboardTheme] = [
        .white,      // factory default — matches KeyboardTheme.selected's fallback
        .black,      // "dark" — iconic dark-mode look; premium, badged when locked
        .blue, .green, .orange, .pink,   // free, visually distinct across the color wheel
        .glass,      // premium — the flagship iOS 26 Liquid Glass material
        .deepPurple  // premium — a rich free-adjacent hue, distinct from the free swatches above
    ]

    /// Local, UI-only "which ring is showing" state. Starts at the persisted theme. Tapping a free
    /// swatch moves this AND persists. Tapping a locked premium swatch moves this WITHOUT
    /// persisting — so the user can preview without an accidental purchase-adjacent commitment.
    private var previewedTheme: KeyboardTheme = KeyboardTheme.selected

    private let swatchStack = UIStackView()
    private var swatchButtons: [KeyboardTheme: SwatchButton] = [:]
    private let proNoteLabel = UILabel()
    private let highContrastSwitch = UISwitch()

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .systemBackground

        // Built here (not viewWillAppear/viewDidAppear) — same reasoning as the comment in
        // OnboardingWowViewController.viewDidLoad: this step is added as a child view controller
        // to the already-visible onboarding container, so viewDidLoad (called exactly once, right
        // when this step first becomes the visible child) is the only appearance-adjacent callback
        // guaranteed to fire — automatic UIKit appearance forwarding doesn't reach it.
        buildLayout()
        refreshSelectionUI()
    }

    private func buildLayout() {
        let headlineLabel = UILabel()
        headlineLabel.text = NSLocalizedString("Make it yours.", comment: "Onboarding LOOK step headline")
        headlineLabel.font = .preferredFont(for: .largeTitle, weight: .bold)
        headlineLabel.textAlignment = .center
        headlineLabel.numberOfLines = 0

        let subtitleLabel = UILabel()
        subtitleLabel.text = NSLocalizedString("Every theme works everywhere you type.", comment: "Onboarding LOOK step subtitle")
        subtitleLabel.font = .preferredFont(forTextStyle: .body)
        subtitleLabel.textColor = .secondaryLabel
        subtitleLabel.textAlignment = .center
        subtitleLabel.numberOfLines = 0

        let swatchScrollView = buildSwatchRow()

        proNoteLabel.text = NSLocalizedString("Included with Pro", comment: "Onboarding LOOK step note shown when previewing a premium theme without unlocking it")
        proNoteLabel.font = .preferredFont(forTextStyle: .footnote)
        proNoteLabel.textColor = .secondaryLabel
        proNoteLabel.textAlignment = .center
        proNoteLabel.numberOfLines = 0
        proNoteLabel.isHidden = true

        let toggleRow = buildHighContrastToggleRow()

        let contentStack = UIStackView(arrangedSubviews: [headlineLabel, subtitleLabel, swatchScrollView, proNoteLabel, toggleRow])
        contentStack.axis = .vertical
        contentStack.spacing = 20
        contentStack.setCustomSpacing(28, after: subtitleLabel)
        contentStack.setCustomSpacing(12, after: swatchScrollView)
        contentStack.setCustomSpacing(28, after: proNoteLabel)
        contentStack.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(contentStack)

        let continueButton = UIButton(type: .system)
        continueButton.setTitle(NSLocalizedString("Continue", comment: "Onboarding LOOK step button to continue to the next step"), for: .normal)
        continueButton.titleLabel?.font = .preferredFont(for: .headline, weight: .bold)
        continueButton.backgroundColor = .primary
        continueButton.titleColor = .white
        continueButton.layer.cornerRadius = 14
        continueButton.translatesAutoresizingMaskIntoConstraints = false
        continueButton.accessibilityIdentifier = "onboarding.look.continue"
        continueButton.addTarget(self, action: #selector(continueTapped), for: .touchUpInside)
        view.addSubview(continueButton)

        NSLayoutConstraint.activate([
            contentStack.leadingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.leadingAnchor, constant: 32),
            contentStack.trailingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.trailingAnchor, constant: -32),
            contentStack.topAnchor.constraint(greaterThanOrEqualTo: view.safeAreaLayoutGuide.topAnchor, constant: 72),
            contentStack.centerYAnchor.constraint(equalTo: view.centerYAnchor, constant: -8),
            contentStack.bottomAnchor.constraint(lessThanOrEqualTo: continueButton.topAnchor, constant: -32),

            continueButton.leadingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.leadingAnchor, constant: 32),
            continueButton.trailingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.trailingAnchor, constant: -32),
            continueButton.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor, constant: -32),
            continueButton.heightAnchor.constraint(equalToConstant: 52)
        ])
    }

    /// Horizontal, scrollable-if-needed row of theme swatches. A `UIScrollView` (rather than a bare
    /// `UIStackView`) so the full 8-swatch curation never gets compressed on narrower phones.
    private func buildSwatchRow() -> UIView {
        swatchStack.axis = .horizontal
        swatchStack.spacing = 16
        swatchStack.alignment = .center
        swatchStack.translatesAutoresizingMaskIntoConstraints = false

        for theme in Self.curatedThemes {
            let button = SwatchButton(theme: theme)
            button.onTap = { [weak self] in self?.swatchTapped(theme) }
            swatchStack.addArrangedSubview(button)
            swatchButtons[theme] = button
        }

        let scrollView = UIScrollView()
        scrollView.showsHorizontalScrollIndicator = false
        scrollView.translatesAutoresizingMaskIntoConstraints = false
        scrollView.addSubview(swatchStack)

        NSLayoutConstraint.activate([
            scrollView.heightAnchor.constraint(equalToConstant: SwatchButton.diameter + 16),
            swatchStack.leadingAnchor.constraint(equalTo: scrollView.contentLayoutGuide.leadingAnchor, constant: 4),
            swatchStack.trailingAnchor.constraint(equalTo: scrollView.contentLayoutGuide.trailingAnchor, constant: -4),
            swatchStack.topAnchor.constraint(equalTo: scrollView.contentLayoutGuide.topAnchor, constant: 8),
            swatchStack.bottomAnchor.constraint(equalTo: scrollView.contentLayoutGuide.bottomAnchor),
            swatchStack.heightAnchor.constraint(equalTo: scrollView.frameLayoutGuide.heightAnchor, constant: -8)
        ])
        return scrollView
    }

    private func buildHighContrastToggleRow() -> UIView {
        let label = UILabel()
        label.text = NSLocalizedString("High-contrast pack row", comment: "Onboarding LOOK step toggle label for accent-tinted pack row keys")
        label.font = .preferredFont(forTextStyle: .body)
        label.numberOfLines = 0

        highContrastSwitch.isOn = UserPrefs.highContrastPackRow
        highContrastSwitch.accessibilityIdentifier = "onboarding.look.highContrast"
        highContrastSwitch.addTarget(self, action: #selector(highContrastChanged), for: .valueChanged)
        highContrastSwitch.setContentHuggingPriority(.required, for: .horizontal)

        let row = UIStackView(arrangedSubviews: [label, highContrastSwitch])
        row.axis = .horizontal
        row.alignment = .center
        row.spacing = 12
        return row
    }

    /// Applies (or, for a locked premium theme, merely previews) the tapped theme, mirroring
    /// `ThemeViewController.collectionView(_:didSelectItemAt:)`'s persistence exactly — no store UI
    /// here, though: onboarding never lock-ambushes.
    private func swatchTapped(_ theme: KeyboardTheme) {
        guard Monetization.isLocked(theme: theme) else {
            KeyboardTheme.selected = theme
            previewedTheme = theme
            SettingsSync.post()
            Analytics.logEvent(name: "onboarding_theme_chosen", attributes: ["theme": theme.rawValue])
            refreshSelectionUI()
            return
        }

        // Locked premium theme: show the ring + inline note, but never persist and never open the store.
        previewedTheme = theme
        refreshSelectionUI()
    }

    private func refreshSelectionUI() {
        for (theme, button) in swatchButtons {
            button.configure(isSelected: theme == previewedTheme, isPremiumBadge: Monetization.isLocked(theme: theme))
        }
        proNoteLabel.isHidden = !Monetization.isLocked(theme: previewedTheme)
    }

    @objc private func highContrastChanged() {
        UserPrefs.highContrastPackRow = highContrastSwitch.isOn
        SettingsSync.post()
    }

    @objc private func continueTapped() {
        onContinue?()
    }
}

// MARK: - Swatch button

/// Circular theme color swatch. Selection is a border ring (matches `ThemeViewController`'s swatch
/// styling); premium themes that are actually locked for the current user get a small "PRO" badge —
/// same condition (`Monetization.isLocked(theme:)`) `ThemeViewController.SwatchCell` uses for its
/// lock badge, so an entitled Pro user sees no badge at all.
private final class SwatchButton: UIControl {
    static let diameter: CGFloat = 40

    let theme: KeyboardTheme
    private let circleView = UIView()
    private let badgeLabel = UILabel()
    var onTap: (() -> Void)?

    init(theme: KeyboardTheme) {
        self.theme = theme
        super.init(frame: .zero)
        translatesAutoresizingMaskIntoConstraints = false
        clipsToBounds = false

        circleView.backgroundColor = theme.color
        circleView.layer.cornerRadius = SwatchButton.diameter / 2
        circleView.layer.borderWidth = 1
        circleView.layer.borderColor = UIColor.separator.cgColor
        circleView.isUserInteractionEnabled = false
        circleView.translatesAutoresizingMaskIntoConstraints = false
        addSubview(circleView)

        badgeLabel.text = NSLocalizedString("PRO", comment: "Small badge on a premium theme swatch in onboarding")
        badgeLabel.font = .systemFont(ofSize: 9, weight: .bold)
        badgeLabel.textColor = .white
        badgeLabel.textAlignment = .center
        badgeLabel.backgroundColor = .primary
        badgeLabel.layer.cornerRadius = 6
        badgeLabel.layer.masksToBounds = true
        badgeLabel.isHidden = true
        badgeLabel.isUserInteractionEnabled = false
        badgeLabel.translatesAutoresizingMaskIntoConstraints = false
        addSubview(badgeLabel)

        addTarget(self, action: #selector(tapped), for: .touchUpInside)

        NSLayoutConstraint.activate([
            widthAnchor.constraint(equalToConstant: SwatchButton.diameter),
            heightAnchor.constraint(equalToConstant: SwatchButton.diameter),

            circleView.leadingAnchor.constraint(equalTo: leadingAnchor),
            circleView.trailingAnchor.constraint(equalTo: trailingAnchor),
            circleView.topAnchor.constraint(equalTo: topAnchor),
            circleView.bottomAnchor.constraint(equalTo: bottomAnchor),

            badgeLabel.widthAnchor.constraint(equalToConstant: 24),
            badgeLabel.heightAnchor.constraint(equalToConstant: 12),
            badgeLabel.centerXAnchor.constraint(equalTo: trailingAnchor, constant: -2),
            badgeLabel.centerYAnchor.constraint(equalTo: topAnchor, constant: 2)
        ])
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    @objc private func tapped() {
        onTap?()
    }

    func configure(isSelected: Bool, isPremiumBadge: Bool) {
        circleView.layer.borderColor = isSelected ? UIColor.primary.cgColor : UIColor.separator.cgColor
        circleView.layer.borderWidth = isSelected ? 3 : 1
        badgeLabel.isHidden = !isPremiumBadge

        var label = theme.name
        if isPremiumBadge {
            label += ", " + NSLocalizedString("Pro theme", comment: "Accessibility label suffix for a premium theme swatch in onboarding")
        }
        if isSelected {
            label += ", " + NSLocalizedString("Selected", comment: "Accessibility label suffix for the currently selected theme swatch in onboarding")
        }
        accessibilityIdentifier = "onboarding.look.swatch.\(theme.rawValue)"
        accessibilityLabel = label
        accessibilityTraits = isSelected ? [.button, .selected] : .button
        isAccessibilityElement = true
    }
}
