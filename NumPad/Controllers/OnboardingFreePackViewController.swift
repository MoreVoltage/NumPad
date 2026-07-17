//
//  OnboardingFreePackViewController.swift
//  NumPad
//
//  FREE PACK step of onboarding: every user may claim ONE à-la-carte pack as permanently free
//  (`Monetization.claimablePacks` / `claimFreePack(_:)`, tested in Phase 1). This is the primary
//  claim surface — the Packs/Store screens carry the same offer for anyone who skips here. See
//  docs/plans/2026-07-16-onboarding-spectacle-plan.md §3 step 2.
//

import UIKit

final class OnboardingFreePackViewController: UIViewController {
    var onContinue: (() -> Void)?

    /// The container consults this to decide whether to insert this step at all — `false` (offer
    /// already claimed, paywall off, RC kill switch, Pro/grandfathered, or every claimable pack
    /// already owned outright) means the step is skipped entirely.
    static var shouldShow: Bool { Monetization.isFreePackClaimOfferActive }

    private var selectedPack: KeyboardType? {
        didSet { updateSelectionState() }
    }

    private var cardsByPack: [KeyboardType: PackCardButton] = [:]
    private let claimButton = UIButton(type: .system)

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .systemBackground
        buildLayout()
        updateSelectionState()

        // Exposure is logged once here (rather than per-card) since the offer is shown as a whole
        // grid, not per-pack — no pack has been chosen yet at this point. Done in viewDidLoad (not
        // viewWillAppear/viewDidAppear) for the same containment reason as the sibling steps: this
        // controller is swapped in as a child of `OnboardingViewController` after the container is
        // already on screen, so automatic appearance-method forwarding never reaches it. viewDidLoad
        // fires exactly once, right when this step first becomes the visible child.
        Analytics.logEvent(name: "free_pack_offer_shown", attributes: ["source": "onboarding"])
    }

    private func buildLayout() {
        let headlineLabel = UILabel()
        headlineLabel.text = NSLocalizedString("Pick your free pack.", comment: "Onboarding FREE PACK step headline")
        headlineLabel.font = .preferredFont(for: .largeTitle, weight: .bold)
        headlineLabel.textAlignment = .center
        headlineLabel.numberOfLines = 0

        let subtitleLabel = UILabel()
        subtitleLabel.text = NSLocalizedString("Math & more are built in. One premium pack is on us — your choice.", comment: "Onboarding FREE PACK step subtitle explaining the one-time free pack offer")
        subtitleLabel.font = .preferredFont(forTextStyle: .body)
        subtitleLabel.textColor = .secondaryLabel
        subtitleLabel.textAlignment = .center
        subtitleLabel.numberOfLines = 0

        let grid = buildGrid()

        claimButton.titleLabel?.font = .preferredFont(for: .headline, weight: .bold)
        claimButton.titleLabel?.numberOfLines = 0
        claimButton.titleLabel?.textAlignment = .center
        claimButton.backgroundColor = .primary
        claimButton.titleColor = .white
        claimButton.layer.cornerRadius = 14
        claimButton.accessibilityIdentifier = "onboarding.freePack.claim"
        claimButton.addTarget(self, action: #selector(claimTapped), for: .touchUpInside)

        let laterButton = UIButton(type: .system)
        laterButton.setTitle(NSLocalizedString("Decide later", comment: "Onboarding FREE PACK step button to skip claiming a pack now and continue"), for: .normal)
        laterButton.titleLabel?.font = .preferredFont(forTextStyle: .subheadline)
        laterButton.accessibilityIdentifier = "onboarding.freePack.later"
        laterButton.addTarget(self, action: #selector(laterTapped), for: .touchUpInside)

        let stack = UIStackView(arrangedSubviews: [headlineLabel, subtitleLabel, grid, claimButton, laterButton])
        stack.axis = .vertical
        stack.spacing = 20
        stack.setCustomSpacing(28, after: subtitleLabel)
        stack.setCustomSpacing(28, after: grid)
        stack.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(stack)

        NSLayoutConstraint.activate([
            stack.leadingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.leadingAnchor, constant: 32),
            stack.trailingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.trailingAnchor, constant: -32),
            stack.topAnchor.constraint(greaterThanOrEqualTo: view.safeAreaLayoutGuide.topAnchor, constant: 64),
            stack.bottomAnchor.constraint(lessThanOrEqualTo: view.safeAreaLayoutGuide.bottomAnchor, constant: -24),
            stack.centerYAnchor.constraint(equalTo: view.centerYAnchor, constant: 8),

            claimButton.heightAnchor.constraint(equalToConstant: 52)
        ])
    }

    /// 2-column grid, one card per `Monetization.claimablePacks` element (paired off two at a time
    /// into fill-equally rows so the grid stays balanced regardless of how many packs are claimable).
    private func buildGrid() -> UIView {
        let columns = 2
        let packs = Monetization.claimablePacks

        let gridStack = UIStackView()
        gridStack.axis = .vertical
        gridStack.spacing = 12
        gridStack.distribution = .fillEqually

        var index = 0
        while index < packs.count {
            let rowPacks = packs[index..<min(index + columns, packs.count)]
            let row = UIStackView()
            row.axis = .horizontal
            row.spacing = 12
            row.distribution = .fillEqually

            for pack in rowPacks {
                let card = PackCardButton(pack: pack)
                card.addTarget(self, action: #selector(cardTapped(_:)), for: .touchUpInside)
                cardsByPack[pack] = card
                row.addArrangedSubview(card)
            }
            // An odd final row still lays out at half width via a transparent spacer, rather than
            // stretching the last card to fill the row.
            if rowPacks.count < columns {
                row.addArrangedSubview(UIView())
            }

            gridStack.addArrangedSubview(row)
            index += columns
        }

        return gridStack
    }

    private func updateSelectionState() {
        for (pack, card) in cardsByPack {
            card.setSelected(pack == selectedPack)
        }

        guard let pack = selectedPack else {
            claimButton.setTitle(NSLocalizedString("Choose a pack to claim", comment: "Onboarding FREE PACK step CTA button title before any pack card is selected"), for: .normal)
            claimButton.isEnabled = false
            claimButton.alpha = 0.5
            return
        }
        claimButton.setTitle(String(format: NSLocalizedString("Claim %@ — free", comment: "Onboarding FREE PACK step CTA button title once a pack is selected; placeholder is the pack's localized name"), pack.name), for: .normal)
        claimButton.isEnabled = true
        claimButton.alpha = 1
    }

    @objc private func cardTapped(_ sender: PackCardButton) {
        selectedPack = sender.pack
    }

    @objc private func claimTapped() {
        guard let pack = selectedPack else { return }
        guard Monetization.claimFreePack(pack) else {
            // One-shot claim already consumed by another surface (stale UI, iPad multi-scene). No
            // error UI here — this is onboarding, not a purchase flow; just move on.
            onContinue?()
            return
        }

        Analytics.logEvent(name: "free_pack_claimed", attributes: ["pack": pack.rawValue, "source": "onboarding"])

        // Claiming also makes the pack the active one — same 3-line sequence as
        // `PacksViewController.select`, so a pack selected by claiming behaves identically to one
        // selected by tapping it in Packs.
        KeyboardType.selected = pack
        SettingsSync.post()
        Analytics.logEvent(name: "keyboard_type", attributes: [Analytics.ParameterValue: pack.rawValue])

        onContinue?()
    }

    @objc private func laterTapped() {
        onContinue?()
    }
}

/// A single selectable pack card in the FREE PACK step's grid. `UIControl` (not `UIButton`) so the
/// emoji + name layout stays simple; the selection ring mirrors `ThemeViewController.SwatchCell`'s
/// pattern — a `.primary`-tinted border marks the selected card.
private final class PackCardButton: UIControl {
    let pack: KeyboardType

    private let emojiLabel = UILabel()
    private let nameLabel = UILabel()

    init(pack: KeyboardType) {
        self.pack = pack
        super.init(frame: .zero)

        emojiLabel.text = PackCardButton.emoji(for: pack)
        emojiLabel.font = .systemFont(ofSize: 32)
        emojiLabel.textAlignment = .center
        emojiLabel.isAccessibilityElement = false

        nameLabel.text = pack.name
        nameLabel.font = .preferredFont(forTextStyle: .subheadline)
        nameLabel.textAlignment = .center
        nameLabel.numberOfLines = 0
        nameLabel.isAccessibilityElement = false

        let stack = UIStackView(arrangedSubviews: [emojiLabel, nameLabel])
        stack.axis = .vertical
        stack.spacing = 6
        stack.alignment = .center
        stack.isUserInteractionEnabled = false
        stack.translatesAutoresizingMaskIntoConstraints = false
        addSubview(stack)

        backgroundColor = .secondarySystemBackground
        layer.cornerRadius = 14
        layer.borderWidth = 2
        layer.borderColor = UIColor.separator.cgColor

        translatesAutoresizingMaskIntoConstraints = false
        heightAnchor.constraint(equalToConstant: 96).isActive = true

        NSLayoutConstraint.activate([
            stack.centerXAnchor.constraint(equalTo: centerXAnchor),
            stack.centerYAnchor.constraint(equalTo: centerYAnchor),
            stack.leadingAnchor.constraint(greaterThanOrEqualTo: leadingAnchor, constant: 8),
            stack.trailingAnchor.constraint(lessThanOrEqualTo: trailingAnchor, constant: -8)
        ])

        isAccessibilityElement = true
        accessibilityIdentifier = "onboarding.freePack.card.\(pack.rawValue)"
        accessibilityLabel = String(format: NSLocalizedString("%@ free pack option", comment: "Accessibility label for a pack card in the onboarding free pack picker; placeholder is the pack's localized name"), pack.name)
        accessibilityTraits = .button

        addTarget(self, action: #selector(touchDown), for: .touchDown)
        addTarget(self, action: #selector(touchUp), for: [.touchUpInside, .touchDragExit, .touchCancel])
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    func setSelected(_ selected: Bool) {
        isSelected = selected
        layer.borderColor = selected ? UIColor.primary.cgColor : UIColor.separator.cgColor
        layer.borderWidth = selected ? 3 : 2
        accessibilityTraits = selected ? [.button, .selected] : .button
    }

    @objc private func touchDown() { alpha = 0.7 }
    @objc private func touchUp() { alpha = 1 }

    private static func emoji(for pack: KeyboardType) -> String {
        switch pack {
        case .finance: return "💰"
        case .symbols: return "🧪"
        case .programmer: return "👨‍💻"
        case .datetime: return "📅"
        case .units: return "📏"
        case .cooking: return "🍳"
        default: return "🔢"
        }
    }
}
