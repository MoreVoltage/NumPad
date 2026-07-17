//
//  OnboardingPacksViewController.swift
//  NumPad
//
//  PACKS step of onboarding (rev 3, docs/plans/2026-07-16-onboarding-spectacle-plan.md §3 step 2):
//  a showcase, not a claim. Math is the universal free pack; the six à-la-carte packs are browsed
//  as a grid of cards, each tappable to a per-pack "in action" demo — deliberately a STATIC
//  SCREEN (owner decision: never a live keyboard rendering): 1-2 scenario scenes in the WELCOME
//  montage's visual language, the pack's real symbols as chips, a one-liner, and the price. A
//  quiet ⭐ Pro row sits on the grid; there is no purchase flow inside the wizard — the
//  finish-screen upsell handoff stays the single conversion moment. The demo is an in-place swap
//  ("Back to packs" returns to the grid); Continue always advances the wizard from either state.
//

import UIKit
import StoreKit

// MARK: - Pure showcase catalog (unit-tested via OnboardingPackShowcaseTests)

/// One pack's showcase content: the grid-card identity plus the "in action" demo screen's scenes,
/// symbol chips, and one-liner. UIKit-free so the catalog is trivially unit-testable; the chips
/// come from the same shared data the real keyboard renders (`PackKeys` / `DateTimeTokens`), never
/// hand-listed, per the plan's mock-accuracy rule.
struct OnboardingPackShowcase: Equatable {
    struct Scene: Equatable {
        /// Context line, e.g. "🧾 Invoicing".
        let context: String
        /// The sample text the pack makes easy to type, e.g. "Total: €1,240.50 (+8.1%)".
        let sample: String
    }

    let pack: KeyboardType
    let emoji: String
    let scenes: [Scene]
    /// The pack row's real key labels, rendered as chips on the demo screen.
    let chips: [String]
    /// One-liner under the chips, e.g. "Every currency symbol, one tap from the numbers."
    let tagline: String

    /// "Finance, in action." — the demo screen's headline (emoji prepended at render time).
    var headline: String {
        String(format: NSLocalizedString("%@, in action.", comment: "Onboarding PACKS demo screen headline; placeholder is the pack's localized name"), pack.name)
    }

    /// The full catalog, in the Store's own à-la-carte order (aliased, not re-derived, so the
    /// wizard and the Store can never disagree about which packs exist or their order).
    static var all: [OnboardingPackShowcase] {
        ProductCatalog.alaCartePacks.compactMap(showcase(for:))
    }

    /// The demo chips for `pack` — `PackKeys` for symbol packs, `DateTimeTokens` labels for the
    /// Date & Time pack (whose row isn't a simple symbol list, so `PackKeys` returns `[]` for it).
    static func chips(for pack: KeyboardType) -> [String] {
        if pack == .datetime { return DateTimeTokens.ordered.map { $0.label } }
        return PackKeys.symbols(for: pack)
    }

    static func showcase(for pack: KeyboardType) -> OnboardingPackShowcase? {
        let scenes: [Scene]
        let emoji: String
        let tagline: String

        switch pack {
        case .finance:
            emoji = "💰"
            scenes = [
                Scene(context: NSLocalizedString("🧾 Invoicing", comment: "Onboarding PACKS Finance demo scene 1 context"),
                      sample: "Total: €1,240.50 (+8.1%)"),
                Scene(context: NSLocalizedString("💬 Splitting the bill", comment: "Onboarding PACKS Finance demo scene 2 context"),
                      sample: "$86 ÷ 4 = 21.5 each")
            ]
            tagline = NSLocalizedString("Every currency symbol, one tap from the numbers.", comment: "Onboarding PACKS Finance demo one-liner")
        case .symbols:
            emoji = "🧪"
            scenes = [
                Scene(context: NSLocalizedString("📐 Geometry homework", comment: "Onboarding PACKS Symbols & Science demo scene 1 context"),
                      sample: "r = 5 → πr² ≈ 78.5"),
                Scene(context: NSLocalizedString("🧪 Lab notes", comment: "Onboarding PACKS Symbols & Science demo scene 2 context"),
                      sample: "23° ± 0.5°, ×3 trials")
            ]
            tagline = NSLocalizedString("Math and science operators, right above the numbers.", comment: "Onboarding PACKS Symbols & Science demo one-liner")
        case .programmer:
            emoji = "👨‍💻"
            scenes = [
                Scene(context: NSLocalizedString("🖥 Code review", comment: "Onboarding PACKS Programmer demo scene 1 context"),
                      sample: "if (flags & 0x0F) != 0"),
                Scene(context: NSLocalizedString("🐛 Quick masks", comment: "Onboarding PACKS Programmer demo scene 2 context"),
                      sample: "mask = 1 << 4 | 0b0010")
            ]
            tagline = NSLocalizedString("Hex, binary, and bitwise ops — no keyboard switching.", comment: "Onboarding PACKS Programmer demo one-liner")
        case .datetime:
            emoji = "📅"
            // Live token values (the same expansion the real keys perform), so the demo shows
            // today's actual date — the pack's whole promise is "always current".
            let now = Date()
            let date = DateTimeTokens.value(for: "date", now: now, locale: .current) ?? "Jul 17, 2026"
            let iso = DateTimeTokens.value(for: "iso", now: now, locale: .current) ?? "2026-07-17"
            scenes = [
                Scene(context: NSLocalizedString("📋 Filling in forms", comment: "Onboarding PACKS Date & Time demo scene 1 context"),
                      sample: String(format: NSLocalizedString("Signed: %@", comment: "Onboarding PACKS Date & Time demo scene 1 sample; placeholder is today's date"), date)),
                Scene(context: NSLocalizedString("🗂 File names", comment: "Onboarding PACKS Date & Time demo scene 2 context"),
                      sample: String(format: NSLocalizedString("backup-%@", comment: "Onboarding PACKS Date & Time demo scene 2 sample file name; placeholder is today's ISO date"), iso))
            ]
            tagline = NSLocalizedString("Today's date and time — one tap, always current.", comment: "Onboarding PACKS Date & Time demo one-liner")
        case .units:
            emoji = "📏"
            scenes = [
                Scene(context: NSLocalizedString("🛒 Shopping abroad", comment: "Onboarding PACKS Units demo scene 1 context"),
                      sample: "2.5 kg ≈ 5.5 lb"),
                Scene(context: NSLocalizedString("🌡 Weather chat", comment: "Onboarding PACKS Units demo scene 2 context"),
                      sample: "22 °C = 71.6 °F")
            ]
            tagline = NSLocalizedString("Type any unit — convert it with a long-press on =.", comment: "Onboarding PACKS Units demo one-liner")
        case .cooking:
            emoji = "🍳"
            scenes = [
                Scene(context: NSLocalizedString("📖 Halving a recipe", comment: "Onboarding PACKS Cooking demo scene 1 context"),
                      sample: "¾ cup → 6 tbsp"),
                Scene(context: NSLocalizedString("⚖️ Metric bakes", comment: "Onboarding PACKS Cooking demo scene 2 context"),
                      sample: "1 cup = 240 ml")
            ]
            tagline = NSLocalizedString("Real fractions and kitchen units, cups to ml built in.", comment: "Onboarding PACKS Cooking demo one-liner")
        default:
            return nil
        }

        return OnboardingPackShowcase(pack: pack, emoji: emoji, scenes: scenes,
                                      chips: chips(for: pack), tagline: tagline)
    }
}

// MARK: - View controller

final class OnboardingPacksViewController: UIViewController {
    var onContinue: (() -> Void)?

    private let showcases = OnboardingPackShowcase.all
    private let scrollView = UIScrollView()
    private var contentStack: UIStackView?

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .systemBackground

        // Both states live inside a scroll view: at default sizes nothing scrolls (content is
        // shorter than the viewport and viewDidLayoutSubviews centers it), but at accessibility
        // Dynamic Type sizes on small devices the demo state (headline + 2 scenes + chip rows +
        // price + CTA + back link) can exceed the safe area — scrolling beats silently clipping
        // the Continue button off-screen.
        scrollView.showsVerticalScrollIndicator = false
        scrollView.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(scrollView)
        NSLayoutConstraint.activate([
            scrollView.leadingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.leadingAnchor),
            scrollView.trailingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.trailingAnchor),
            // Clears the container's progress-dots/Skip row, mirroring the old fixed top inset.
            scrollView.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 44),
            scrollView.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor, constant: -16)
        ])

        showGrid(animated: false)
    }

    /// Centers shorter-than-viewport content vertically (the pre-scroll-view look) by splitting
    /// the leftover space into a top content inset; taller content gets inset 0 and just scrolls.
    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        let excess = scrollView.bounds.height - scrollView.contentSize.height
        scrollView.contentInset.top = max(0, excess / 2)
    }

    // MARK: State swap (grid <-> per-pack demo, in place)

    private func showGrid(animated: Bool) {
        swapContent(to: buildGridStack(), animated: animated)
    }

    private func showDemo(for showcase: OnboardingPackShowcase) {
        Analytics.logEvent(name: "onboarding_pack_demo_viewed", attributes: ["pack": showcase.pack.rawValue])
        swapContent(to: buildDemoStack(for: showcase), animated: true)
        UIAccessibility.post(notification: .screenChanged, argument: showcase.headline)
    }

    private func swapContent(to stack: UIStackView, animated: Bool) {
        contentStack?.removeFromSuperview()
        stack.translatesAutoresizingMaskIntoConstraints = false
        scrollView.addSubview(stack)
        contentStack = stack

        NSLayoutConstraint.activate([
            stack.leadingAnchor.constraint(equalTo: scrollView.contentLayoutGuide.leadingAnchor, constant: 32),
            stack.trailingAnchor.constraint(equalTo: scrollView.contentLayoutGuide.trailingAnchor, constant: -32),
            stack.topAnchor.constraint(equalTo: scrollView.contentLayoutGuide.topAnchor, constant: 8),
            stack.bottomAnchor.constraint(equalTo: scrollView.contentLayoutGuide.bottomAnchor, constant: -8),
            stack.widthAnchor.constraint(equalTo: scrollView.frameLayoutGuide.widthAnchor, constant: -64)
        ])
        // A grid <-> demo swap starts the new state from the top, not wherever the old one was.
        scrollView.setContentOffset(CGPoint(x: 0, y: -scrollView.adjustedContentInset.top), animated: false)

        guard animated, !UIAccessibility.isReduceMotionEnabled else { return }
        stack.alpha = 0
        UIView.animate(withDuration: 0.25) { stack.alpha = 1 }
    }

    // MARK: Grid state

    private func buildGridStack() -> UIStackView {
        let headlineLabel = UILabel()
        headlineLabel.text = NSLocalizedString("Math is built in. Meet the packs.", comment: "Onboarding PACKS step headline")
        headlineLabel.font = .preferredFont(for: .title1, weight: .bold)
        headlineLabel.textAlignment = .center
        headlineLabel.numberOfLines = 0
        headlineLabel.adjustsFontForContentSizeCategory = true

        let subtitleLabel = UILabel()
        subtitleLabel.text = String(format: NSLocalizedString("Six specialist packs, %@ each — or everything with Pro. Tap one to see it in action.", comment: "Onboarding PACKS step subtitle; placeholder is the localized à-la-carte pack price"), packPriceText(for: showcases.first?.pack))
        subtitleLabel.font = .preferredFont(forTextStyle: .body)
        subtitleLabel.textColor = .secondaryLabel
        subtitleLabel.textAlignment = .center
        subtitleLabel.numberOfLines = 0
        subtitleLabel.adjustsFontForContentSizeCategory = true

        let stack = UIStackView(arrangedSubviews: [headlineLabel, subtitleLabel, buildGrid(), buildProRow(), buildContinueButton()])
        stack.axis = .vertical
        stack.spacing = 16
        stack.setCustomSpacing(24, after: subtitleLabel)
        stack.setCustomSpacing(24, after: stack.arrangedSubviews[2])
        return stack
    }

    /// 2-column grid, one card per showcase (paired off two at a time into fill-equally rows,
    /// mirroring the claim step this replaced).
    private func buildGrid() -> UIView {
        let columns = 2
        let gridStack = UIStackView()
        gridStack.axis = .vertical
        gridStack.spacing = 12
        gridStack.distribution = .fillEqually

        var index = 0
        while index < showcases.count {
            let rowShowcases = showcases[index..<min(index + columns, showcases.count)]
            let row = UIStackView()
            row.axis = .horizontal
            row.spacing = 12
            row.distribution = .fillEqually

            for showcase in rowShowcases {
                let card = PackShowcaseCard(showcase: showcase)
                card.addTarget(self, action: #selector(cardTapped(_:)), for: .touchUpInside)
                row.addArrangedSubview(card)
            }
            if rowShowcases.count < columns {
                row.addArrangedSubview(UIView())
            }

            gridStack.addArrangedSubview(row)
            index += columns
        }

        return gridStack
    }

    /// The quiet ⭐ Pro row — informational only; there is deliberately no purchase flow inside
    /// the wizard (the finish-screen upsell handoff is the single conversion moment).
    private func buildProRow() -> UIView {
        let starLabel = UILabel()
        starLabel.text = "⭐"
        starLabel.font = .systemFont(ofSize: 22)
        starLabel.setContentHuggingPriority(.required, for: .horizontal)
        starLabel.isAccessibilityElement = false

        let textLabel = UILabel()
        let proName = NSLocalizedString("NumPad Pro", comment: "Onboarding PACKS step Pro row product name")
        let proDetail = NSLocalizedString(" — every pack, premium themes, the custom keyboard. Once, forever.", comment: "Onboarding PACKS step Pro row detail following the product name")
        let text = NSMutableAttributedString(string: proName, attributes: [.font: UIFont.preferredFont(for: .footnote, weight: .bold)])
        text.append(NSAttributedString(string: proDetail, attributes: [.font: UIFont.preferredFont(forTextStyle: .footnote)]))
        textLabel.attributedText = text
        textLabel.textColor = .secondaryLabel
        textLabel.numberOfLines = 0
        textLabel.adjustsFontForContentSizeCategory = true

        let row = UIStackView(arrangedSubviews: [starLabel, textLabel])
        row.axis = .horizontal
        row.spacing = 10
        row.alignment = .center
        row.isLayoutMarginsRelativeArrangement = true
        row.layoutMargins = UIEdgeInsets(top: 10, left: 12, bottom: 10, right: 12)

        let container = UIView()
        container.backgroundColor = .secondarySystemBackground
        container.layer.cornerRadius = 12
        row.translatesAutoresizingMaskIntoConstraints = false
        container.addSubview(row)
        NSLayoutConstraint.activate([
            row.leadingAnchor.constraint(equalTo: container.leadingAnchor),
            row.trailingAnchor.constraint(equalTo: container.trailingAnchor),
            row.topAnchor.constraint(equalTo: container.topAnchor),
            row.bottomAnchor.constraint(equalTo: container.bottomAnchor)
        ])

        container.isAccessibilityElement = true
        container.accessibilityIdentifier = "onboarding.packs.pro"
        container.accessibilityLabel = proName + proDetail
        return container
    }

    // MARK: Demo state ("in action" — a static screen, never a live keyboard)

    private func buildDemoStack(for showcase: OnboardingPackShowcase) -> UIStackView {
        let headlineLabel = UILabel()
        headlineLabel.text = "\(showcase.emoji) \(showcase.headline)"
        headlineLabel.font = .preferredFont(for: .title1, weight: .bold)
        headlineLabel.textAlignment = .center
        headlineLabel.numberOfLines = 0
        headlineLabel.adjustsFontForContentSizeCategory = true

        var arranged: [UIView] = [headlineLabel]
        let sceneViews = showcase.scenes.map(SceneCardView.init(scene:))
        arranged.append(contentsOf: sceneViews)
        arranged.append(buildChipRows(for: showcase.chips))

        let taglineLabel = UILabel()
        taglineLabel.text = showcase.tagline
        taglineLabel.font = .preferredFont(forTextStyle: .footnote)
        taglineLabel.textColor = .secondaryLabel
        taglineLabel.textAlignment = .center
        taglineLabel.numberOfLines = 0
        taglineLabel.adjustsFontForContentSizeCategory = true
        arranged.append(taglineLabel)

        let priceLabel = UILabel()
        priceLabel.text = String(format: NSLocalizedString("%@ · or included with Pro", comment: "Onboarding PACKS demo screen price line; placeholder is the pack's localized price"), packPriceText(for: showcase.pack))
        priceLabel.font = .preferredFont(forTextStyle: .footnote)
        priceLabel.textColor = .secondaryLabel
        priceLabel.textAlignment = .center
        priceLabel.adjustsFontForContentSizeCategory = true
        arranged.append(priceLabel)

        arranged.append(buildContinueButton())

        let backButton = UIButton(type: .system)
        backButton.setTitle(NSLocalizedString("‹ Back to packs", comment: "Onboarding PACKS demo screen ghost button returning to the pack grid"), for: .normal)
        backButton.titleLabel?.font = .preferredFont(forTextStyle: .subheadline)
        backButton.accessibilityIdentifier = "onboarding.packs.back"
        backButton.addTarget(self, action: #selector(backTapped), for: .touchUpInside)
        arranged.append(backButton)

        let stack = UIStackView(arrangedSubviews: arranged)
        stack.axis = .vertical
        stack.spacing = 14
        stack.setCustomSpacing(22, after: headlineLabel)
        if let lastScene = sceneViews.last {
            stack.setCustomSpacing(18, after: lastScene)
        }
        stack.setCustomSpacing(8, after: taglineLabel)
        stack.setCustomSpacing(18, after: priceLabel)
        return stack
    }

    /// The pack's real key labels as capsule chips, chunked into centered rows of up to 6 so 10-11
    /// chips wrap instead of overflowing narrow screens.
    private func buildChipRows(for chips: [String]) -> UIView {
        let rowsStack = UIStackView()
        rowsStack.axis = .vertical
        rowsStack.spacing = 6
        rowsStack.alignment = .center

        let perRow = 6
        var index = 0
        while index < chips.count {
            let row = UIStackView(arrangedSubviews: chips[index..<min(index + perRow, chips.count)].map(Self.makeChip(label:)))
            row.axis = .horizontal
            row.spacing = 6
            rowsStack.addArrangedSubview(row)
            index += perRow
        }

        // One element describing the whole row set beats a dozen one-symbol VoiceOver stops.
        rowsStack.isAccessibilityElement = true
        rowsStack.accessibilityLabel = String(format: NSLocalizedString("Pack keys: %@", comment: "Accessibility label listing a pack's key symbols on the onboarding demo screen; placeholder is the comma-separated symbols"), chips.joined(separator: ", "))
        return rowsStack
    }

    private static func makeChip(label: String) -> UIView {
        let chip = UILabel()
        chip.text = label
        chip.font = .preferredFont(for: .footnote, weight: .semibold)
        chip.textColor = .label
        chip.textAlignment = .center
        chip.backgroundColor = .tertiarySystemFill
        chip.layer.cornerRadius = 11
        chip.layer.masksToBounds = true
        chip.isAccessibilityElement = false
        chip.translatesAutoresizingMaskIntoConstraints = false
        chip.widthAnchor.constraint(greaterThanOrEqualToConstant: 34).isActive = true
        chip.heightAnchor.constraint(equalToConstant: 26).isActive = true
        return chip
    }

    // MARK: Shared pieces

    /// Continue always advances the wizard, from either state — rebuilt per state swap, so exactly
    /// one element carries the identifier at a time (mirrors the TRY IT step's "done" pattern).
    private func buildContinueButton() -> UIButton {
        let button = UIButton(type: .system)
        button.setTitle(NSLocalizedString("Continue", comment: "Onboarding PACKS step button to continue to the next step"), for: .normal)
        button.titleLabel?.font = .preferredFont(for: .headline, weight: .bold)
        button.backgroundColor = .primary
        button.titleColor = .white
        button.layer.cornerRadius = 14
        button.accessibilityIdentifier = "onboarding.packs.continue"
        button.addTarget(self, action: #selector(continueTapped), for: .touchUpInside)
        button.heightAnchor.constraint(equalToConstant: 52).isActive = true
        return button
    }

    /// The pack's localized store price, falling back to the catalog's known price when StoreKit
    /// hasn't delivered products yet (this step can appear seconds after cold launch, before
    /// `StoreManager.start()`'s async product load lands).
    private func packPriceText(for pack: KeyboardType?) -> String {
        guard let pack = pack else { return "$1.99" }
        return StoreManager.shared.product(for: pack)?.displayPrice ?? "$1.99"
    }

    // MARK: Actions

    @objc private func cardTapped(_ sender: PackShowcaseCard) {
        showDemo(for: sender.showcase)
    }

    @objc private func backTapped() {
        showGrid(animated: true)
    }

    @objc private func continueTapped() {
        onContinue?()
    }
}

// MARK: - Grid card

/// A single tappable pack card in the showcase grid: emoji, name, and a "See it ▸" hint. Same
/// `UIControl` shape as the claim step's old cards, minus selection state — tapping now opens the
/// demo instead of arming a claim.
private final class PackShowcaseCard: UIControl {
    let showcase: OnboardingPackShowcase

    init(showcase: OnboardingPackShowcase) {
        self.showcase = showcase
        super.init(frame: .zero)

        let emojiLabel = UILabel()
        emojiLabel.text = showcase.emoji
        emojiLabel.font = .systemFont(ofSize: 30)
        emojiLabel.textAlignment = .center
        emojiLabel.isAccessibilityElement = false

        let nameLabel = UILabel()
        nameLabel.text = showcase.pack.name
        nameLabel.font = .preferredFont(forTextStyle: .subheadline)
        nameLabel.textAlignment = .center
        nameLabel.numberOfLines = 0
        nameLabel.adjustsFontForContentSizeCategory = true
        nameLabel.isAccessibilityElement = false

        let hintLabel = UILabel()
        hintLabel.text = NSLocalizedString("See it ▸", comment: "Onboarding PACKS grid card hint that tapping shows the pack in action")
        hintLabel.font = .preferredFont(for: .caption2, weight: .bold)
        hintLabel.textColor = .primary
        hintLabel.textAlignment = .center
        hintLabel.isAccessibilityElement = false

        let stack = UIStackView(arrangedSubviews: [emojiLabel, nameLabel, hintLabel])
        stack.axis = .vertical
        stack.spacing = 3
        stack.alignment = .center
        stack.isUserInteractionEnabled = false
        stack.translatesAutoresizingMaskIntoConstraints = false
        addSubview(stack)

        backgroundColor = .secondarySystemBackground
        layer.cornerRadius = 14
        layer.borderWidth = 1.5
        layer.borderColor = UIColor.separator.cgColor

        translatesAutoresizingMaskIntoConstraints = false
        heightAnchor.constraint(equalToConstant: 92).isActive = true

        NSLayoutConstraint.activate([
            stack.centerXAnchor.constraint(equalTo: centerXAnchor),
            stack.centerYAnchor.constraint(equalTo: centerYAnchor),
            stack.leadingAnchor.constraint(greaterThanOrEqualTo: leadingAnchor, constant: 8),
            stack.trailingAnchor.constraint(lessThanOrEqualTo: trailingAnchor, constant: -8)
        ])

        isAccessibilityElement = true
        accessibilityIdentifier = "onboarding.packs.card.\(showcase.pack.rawValue)"
        accessibilityLabel = showcase.pack.name
        accessibilityHint = NSLocalizedString("Shows the pack in action.", comment: "Accessibility hint for a pack card in the onboarding packs showcase grid")
        accessibilityTraits = .button

        addTarget(self, action: #selector(touchDown), for: .touchDown)
        addTarget(self, action: #selector(touchUp), for: [.touchUpInside, .touchDragExit, .touchCancel])
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    @objc private func touchDown() { alpha = 0.7 }
    @objc private func touchUp() { alpha = 1 }
}

// MARK: - Demo scene card

/// One scenario scene on the demo screen: a context line over a field-style sample — the WELCOME
/// montage's visual language (`ScenarioCardView`), fully settled and static.
private final class SceneCardView: UIView {
    init(scene: OnboardingPackShowcase.Scene) {
        super.init(frame: .zero)
        backgroundColor = .secondarySystemBackground
        layer.cornerRadius = 12

        let contextLabel = UILabel()
        contextLabel.text = scene.context
        contextLabel.font = .preferredFont(for: .caption1, weight: .semibold)
        contextLabel.textColor = .secondaryLabel
        contextLabel.numberOfLines = 0
        contextLabel.adjustsFontForContentSizeCategory = true

        let sampleLabel = UILabel()
        sampleLabel.text = scene.sample
        sampleLabel.font = .monospacedDigitSystemFont(ofSize: 19, weight: .medium)
        sampleLabel.textColor = .label
        sampleLabel.numberOfLines = 0
        sampleLabel.adjustsFontSizeToFitWidth = true
        sampleLabel.minimumScaleFactor = 0.7

        let stack = UIStackView(arrangedSubviews: [contextLabel, sampleLabel])
        stack.axis = .vertical
        stack.spacing = 4
        stack.translatesAutoresizingMaskIntoConstraints = false
        addSubview(stack)
        NSLayoutConstraint.activate([
            stack.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 14),
            stack.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -14),
            stack.topAnchor.constraint(equalTo: topAnchor, constant: 10),
            stack.bottomAnchor.constraint(equalTo: bottomAnchor, constant: -10)
        ])

        isAccessibilityElement = true
        accessibilityLabel = "\(scene.context): \(scene.sample)"
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }
}
