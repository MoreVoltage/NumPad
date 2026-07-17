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
    private let mockView = OnboardingKeyboardMockView()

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

        // A pack row (rather than the bare default numpad) is what makes the high-contrast toggle
        // above have a visible payoff — Math, the universal free pack (rev 3).
        mockView.setPack(.math)
    }

    private func buildLayout() {
        let headlineLabel = UILabel()
        headlineLabel.text = NSLocalizedString("Make it yours.", comment: "Onboarding LOOK step headline")
        headlineLabel.font = .preferredFont(for: .largeTitle, weight: .bold)
        headlineLabel.textAlignment = .center
        headlineLabel.numberOfLines = 0
        headlineLabel.adjustsFontForContentSizeCategory = true

        let subtitleLabel = UILabel()
        subtitleLabel.text = NSLocalizedString("Every theme works everywhere you type.", comment: "Onboarding LOOK step subtitle")
        subtitleLabel.font = .preferredFont(forTextStyle: .body)
        subtitleLabel.textColor = .secondaryLabel
        subtitleLabel.textAlignment = .center
        subtitleLabel.numberOfLines = 0
        subtitleLabel.adjustsFontForContentSizeCategory = true

        let swatchScrollView = buildSwatchRow()

        // The full Pro explanation (owner note, 2.0.1 pass): previewing a Pro color must say BOTH
        // that it's part of Pro AND what Pro gets them. The text is set permanently and toggled
        // via alpha (never isHidden) so the caption's space is always reserved — showing it must
        // not shove the toggle/preview/CTA down (the old show/hide reflowed the whole column).
        proNoteLabel.text = NSLocalizedString("This look is part of NumPad Pro — preview it now. Pro unlocks it plus every pack and the custom keyboard, once, forever.", comment: "Onboarding LOOK step note shown when previewing a premium theme without owning Pro")
        proNoteLabel.font = .preferredFont(forTextStyle: .footnote)
        proNoteLabel.textColor = .secondaryLabel
        proNoteLabel.textAlignment = .center
        proNoteLabel.numberOfLines = 0
        proNoteLabel.adjustsFontForContentSizeCategory = true
        proNoteLabel.alpha = 0

        let toggleRow = buildHighContrastToggleRow()

        // Two stacks (rather than one) so the gap between them — not any gap inside either — is the
        // single flexible joint that absorbs slack on tall screens, same technique
        // OnboardingWowViewController uses between its subtitle and scenario card: everything above
        // the joint sits at a fixed offset from the top, everything from the joint down (through the
        // keyboard preview to the CTA) stays tightly packed, so extra room on a Pro Max shows up as
        // one balanced gap instead of the preview drifting away from its toggle.
        let headerStack = UIStackView(arrangedSubviews: [headlineLabel, subtitleLabel])
        headerStack.axis = .vertical
        headerStack.spacing = 6
        headerStack.translatesAutoresizingMaskIntoConstraints = false

        let pickerStack = UIStackView(arrangedSubviews: [swatchScrollView, proNoteLabel, toggleRow])
        pickerStack.axis = .vertical
        pickerStack.spacing = 16
        pickerStack.setCustomSpacing(8, after: swatchScrollView)
        pickerStack.translatesAutoresizingMaskIntoConstraints = false

        mockView.translatesAutoresizingMaskIntoConstraints = false

        view.addSubview(headerStack)
        view.addSubview(pickerStack)
        view.addSubview(mockView)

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

        // `groupGuide` spans the full header→CTA space; `groupContentGuide` exactly bounds the
        // picker+preview group's own vertical extent (pickerStack.top...mockView.bottom). Centering
        // the latter's centerY inside the former (soft priority, below) is what keeps the group from
        // collecting all the slack at either end on a tall device — a single flexible joint at
        // pickerStack.top made the whole group hug the CTA instead.
        let groupGuide = UILayoutGuide()
        view.addLayoutGuide(groupGuide)
        let groupContentGuide = UILayoutGuide()
        view.addLayoutGuide(groupContentGuide)

        NSLayoutConstraint.activate([
            // Headline sits just under the container's dots/skip row (OnboardingViewController pins
            // those at safeArea.top + 8), matching the sibling steps' top-anchored headline pattern.
            headerStack.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 88),
            headerStack.leadingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.leadingAnchor, constant: 32),
            headerStack.trailingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.trailingAnchor, constant: -32),

            groupGuide.topAnchor.constraint(equalTo: headerStack.bottomAnchor),
            groupGuide.bottomAnchor.constraint(equalTo: continueButton.topAnchor),

            pickerStack.leadingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.leadingAnchor, constant: 32),
            pickerStack.trailingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.trailingAnchor, constant: -32),

            // Mock view keeps a fixed offset from the picker stack — the two move as one group, only
            // the group's overall position (via pickerStack.top / mockView.bottom below) is flexible.
            mockView.topAnchor.constraint(equalTo: pickerStack.bottomAnchor, constant: 16),
            mockView.leadingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.leadingAnchor, constant: 24),
            mockView.trailingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.trailingAnchor, constant: -24),

            groupContentGuide.topAnchor.constraint(equalTo: pickerStack.topAnchor),
            groupContentGuide.bottomAnchor.constraint(equalTo: mockView.bottomAnchor),

            continueButton.leadingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.leadingAnchor, constant: 32),
            continueButton.trailingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.trailingAnchor, constant: -32),
            continueButton.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor, constant: -32),
            continueButton.heightAnchor.constraint(equalToConstant: 52)
        ])

        // Soft centering: tries to put the group's midpoint at the header↔CTA space's midpoint.
        let centerGroup = groupContentGuide.centerYAnchor.constraint(equalTo: groupGuide.centerYAnchor)
        centerGroup.priority = .defaultHigh

        // Safety pins: win over the soft centering above whenever there isn't room for both, so
        // SE-class heights degrade to "as centered as possible" rather than breaking constraints.
        let topSafety = pickerStack.topAnchor.constraint(greaterThanOrEqualTo: groupGuide.topAnchor, constant: 20)
        topSafety.priority = UILayoutPriority(999)
        let bottomSafety = mockView.bottomAnchor.constraint(lessThanOrEqualTo: groupGuide.bottomAnchor, constant: -16)
        bottomSafety.priority = UILayoutPriority(999)

        NSLayoutConstraint.activate([centerGroup, topSafety, bottomSafety])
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
            // Clears any prior premium-theme preview override so the mock goes back to reading the
            // theme it just persisted — the "live repaint" payoff for a free choice.
            mockView.overrideTheme(nil)
            return
        }

        // Locked premium theme: show the ring + inline note, but never persist and never open the
        // store — the mock previews the look without committing to it.
        previewedTheme = theme
        refreshSelectionUI()
        mockView.overrideTheme(theme)
    }

    private func refreshSelectionUI() {
        for (theme, button) in swatchButtons {
            button.configure(isSelected: theme == previewedTheme, isPremiumBadge: Monetization.isLocked(theme: theme))
        }
        // Alpha, not isHidden: the note's space stays reserved either way (no layout shift).
        proNoteLabel.alpha = Monetization.isLocked(theme: previewedTheme) ? 1 : 0
    }

    @objc private func highContrastChanged() {
        UserPrefs.highContrastPackRow = highContrastSwitch.isOn
        SettingsSync.post()
        mockView.refreshPackRowStyling()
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
