//
//  OnboardingPacksViewController.swift
//  NumPad
//
//  PACKS step of onboarding (rev 3, revised after the 2.0.1 device pass): a showcase, not a
//  claim. Math is the universal free pack; the six à-la-carte packs are an ACCORDION — expanding
//  a pack reveals the shared display-only keyboard mock wearing that pack's REAL row (the same
//  OnboardingMockLayout data every onboarding keyboard renders from), 1-2 scenario scenes in the
//  WELCOME montage's visual language, and a one-liner. At most one pack is expanded at a time.
//  The ⭐ Pro row is tappable (owner note): an in-place two-page flow — full description, then a
//  DIRECT purchase page (StoreManager, source="onboarding"), with an RC-gated timed-sale
//  experiment (`OnboardingProSale`, off until the sale SKU exists in App Store Connect).
//  Continue always advances the wizard from the list state.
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

    // Accordion state: at most one pack expanded; ONE shared keyboard mock migrates into the
    // expanded row (a mock per row would cost 6x the view tree for something never visible twice).
    private var accordionRows: [KeyboardType: PackAccordionRow] = [:]
    private var expandedPack: KeyboardType?
    private let accordionMock = OnboardingKeyboardMockView()

    // Pro purchase state
    private var isPurchasing = false
    private var saleTimer: Timer?
    private weak var saleCountdownLabel: UILabel?

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .systemBackground

        // Everything lives in a scroll view: at default sizes little or nothing scrolls (content
        // shorter than the viewport is centered by viewDidLayoutSubviews), but an expanded
        // accordion row — or accessibility Dynamic Type — can exceed the safe area, and scrolling
        // beats clipping the Continue button off-screen.
        scrollView.showsVerticalScrollIndicator = false
        scrollView.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(scrollView)
        NSLayoutConstraint.activate([
            scrollView.leadingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.leadingAnchor),
            scrollView.trailingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.trailingAnchor),
            // Clears the container's progress-dots/Skip row.
            scrollView.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 44),
            scrollView.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor, constant: -16)
        ])

        showList(animated: false)
    }

    deinit {
        saleTimer?.invalidate()
    }

    /// Centers shorter-than-viewport content vertically by splitting the leftover space into a
    /// top content inset; taller content gets inset 0 and just scrolls.
    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        updateCenteringInset()
    }

    /// Also called explicitly after accordion expand/collapse settles: growing the scroll view's
    /// CONTENT doesn't re-run the controller's viewDidLayoutSubviews, so a stale centered inset
    /// would otherwise leave a large dead gap above newly-tall content (seen on the iPad pass).
    private func updateCenteringInset() {
        let excess = scrollView.bounds.height - scrollView.contentSize.height
        scrollView.contentInset.top = max(0, excess / 2)
    }

    // MARK: State swaps (accordion list <-> Pro description <-> Pro purchase, all in place)

    private func showList(animated: Bool) {
        swapContent(to: buildListStack(), animated: animated)
    }

    private func showProDescription(animated: Bool) {
        Analytics.logEvent(name: "onboarding_pro_page_viewed", attributes: ["page": "description"])
        swapContent(to: buildProDescriptionStack(), animated: animated)
    }

    private func showProPurchase(animated: Bool) {
        Analytics.logEvent(name: "onboarding_pro_page_viewed", attributes: ["page": "pricing"])
        swapContent(to: buildProPurchaseStack(), animated: animated)
    }

    private func swapContent(to stack: UIStackView, animated: Bool) {
        saleTimer?.invalidate()
        saleTimer = nil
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
        // Every swap starts the new state from the top, not wherever the old one was scrolled.
        scrollView.setContentOffset(CGPoint(x: 0, y: -scrollView.adjustedContentInset.top), animated: false)

        guard animated, !UIAccessibility.isReduceMotionEnabled else { return }
        stack.alpha = 0
        UIView.animate(withDuration: 0.25) { stack.alpha = 1 }
    }

    // MARK: Accordion list state

    private func buildListStack() -> UIStackView {
        expandedPack = nil
        accordionRows = [:]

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

        let accordionStack = UIStackView()
        accordionStack.axis = .vertical
        accordionStack.spacing = 10
        for showcase in showcases {
            let price = Monetization.isLocked(pack: showcase.pack) ? packPriceText(for: showcase.pack) : nil
            let row = PackAccordionRow(showcase: showcase, priceText: price)
            row.onToggle = { [weak self] in self?.toggleRow(showcase.pack) }
            accordionRows[showcase.pack] = row
            accordionStack.addArrangedSubview(row)
        }

        let stack = UIStackView(arrangedSubviews: [headlineLabel, subtitleLabel, accordionStack, buildProRow(), buildContinueButton()])
        stack.axis = .vertical
        stack.spacing = 16
        stack.setCustomSpacing(20, after: subtitleLabel)
        stack.setCustomSpacing(20, after: accordionStack)
        return stack
    }

    /// Expands `pack` (collapsing any other), or collapses it when it was the expanded one.
    private func toggleRow(_ pack: KeyboardType) {
        let animate = !UIAccessibility.isReduceMotionEnabled

        guard expandedPack != pack else {
            expandedPack = nil
            accordionRows[pack]?.setExpanded(false, animated: animate)
            DispatchQueue.main.asyncAfter(deadline: .now() + (animate ? 0.45 : 0)) { [weak self] in
                self?.updateCenteringInset()
            }
            return
        }

        if let previous = expandedPack {
            accordionRows[previous]?.setExpanded(false, animated: animate)
        }
        expandedPack = pack
        guard let row = accordionRows[pack] else { return }

        // The shared mock migrates into this row's body, showing the pack's REAL row (same
        // OnboardingMockLayout data as every onboarding keyboard — the "keys" the owner asked
        // the accordion to show).
        accordionMock.setPack(pack)
        row.installMock(accordionMock)
        row.setExpanded(true, animated: animate)
        Analytics.logEvent(name: "onboarding_pack_demo_viewed", attributes: ["pack": pack.rawValue])

        // Bring the expanded body into view once its height has settled — after refreshing the
        // centering inset, which the content-size change alone doesn't recompute.
        DispatchQueue.main.asyncAfter(deadline: .now() + (animate ? 0.35 : 0)) { [weak self] in
            guard let self = self, self.expandedPack == pack, let stack = self.contentStack else { return }
            self.view.layoutIfNeeded()
            self.updateCenteringInset()
            let frame = stack.convert(row.frame, from: row.superview)
            self.scrollView.scrollRectToVisible(frame.insetBy(dx: 0, dy: -12), animated: animate)
        }
    }

    /// The ⭐ Pro row — now tappable (owner note, 2.0.1 pass): opens the two-page Pro flow
    /// (full description, then direct purchase).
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
        textLabel.isAccessibilityElement = false

        let chevron = UIImageView(image: UIImage(systemName: "chevron.right"))
        chevron.tintColor = .tertiaryLabel
        chevron.contentMode = .scaleAspectFit
        chevron.setContentHuggingPriority(.required, for: .horizontal)
        chevron.isAccessibilityElement = false

        let row = UIStackView(arrangedSubviews: [starLabel, textLabel, chevron])
        row.axis = .horizontal
        row.spacing = 10
        row.alignment = .center
        row.isLayoutMarginsRelativeArrangement = true
        row.layoutMargins = UIEdgeInsets(top: 10, left: 12, bottom: 10, right: 12)
        row.isUserInteractionEnabled = false

        let control = OnboardingRowControl()
        control.backgroundColor = .secondarySystemBackground
        control.layer.cornerRadius = 12
        row.translatesAutoresizingMaskIntoConstraints = false
        control.addSubview(row)
        NSLayoutConstraint.activate([
            row.leadingAnchor.constraint(equalTo: control.leadingAnchor),
            row.trailingAnchor.constraint(equalTo: control.trailingAnchor),
            row.topAnchor.constraint(equalTo: control.topAnchor),
            row.bottomAnchor.constraint(equalTo: control.bottomAnchor)
        ])
        control.addTarget(self, action: #selector(proRowTapped), for: .touchUpInside)

        control.isAccessibilityElement = true
        control.accessibilityIdentifier = "onboarding.packs.pro"
        control.accessibilityLabel = proName + proDetail
        control.accessibilityHint = NSLocalizedString("Shows everything Pro includes.", comment: "Accessibility hint for the Pro row in the onboarding packs step")
        control.accessibilityTraits = .button
        return control
    }

    // MARK: Pro page 1 — full description

    private func buildProDescriptionStack() -> UIStackView {
        let headlineLabel = UILabel()
        headlineLabel.text = NSLocalizedString("⭐ NumPad Pro", comment: "Onboarding Pro description page headline")
        headlineLabel.font = .preferredFont(for: .title1, weight: .bold)
        headlineLabel.textAlignment = .center
        headlineLabel.numberOfLines = 0
        headlineLabel.adjustsFontForContentSizeCategory = true

        let subtitleLabel = UILabel()
        subtitleLabel.text = NSLocalizedString("One purchase, everything unlocked. No subscription — yours forever.", comment: "Onboarding Pro description page subtitle")
        subtitleLabel.font = .preferredFont(forTextStyle: .body)
        subtitleLabel.textColor = .secondaryLabel
        subtitleLabel.textAlignment = .center
        subtitleLabel.numberOfLines = 0
        subtitleLabel.adjustsFontForContentSizeCategory = true

        let benefits: [(icon: String, text: String)] = [
            ("square.grid.2x2", NSLocalizedString("Every pack — all six today, and every future pack", comment: "Onboarding Pro description benefit: packs")),
            ("paintpalette", NSLocalizedString("Premium themes, including Liquid Glass", comment: "Onboarding Pro description benefit: themes")),
            ("keyboard", NSLocalizedString("The Custom Keyboard — build your own layout", comment: "Onboarding Pro description benefit: custom keyboard")),
            ("icloud", NSLocalizedString("iCloud sync across your devices", comment: "Onboarding Pro description benefit: iCloud sync")),
            ("ipad", NSLocalizedString("Kiosk keyboard height on iPad", comment: "Onboarding Pro description benefit: kiosk height"))
        ]
        let benefitsStack = UIStackView(arrangedSubviews: benefits.map { Self.makeBenefitRow(icon: $0.icon, text: $0.text) })
        benefitsStack.axis = .vertical
        benefitsStack.spacing = 14

        let pricingButton = UIButton(type: .system)
        pricingButton.setTitle(NSLocalizedString("See pricing", comment: "Onboarding Pro description page CTA opening the purchase page"), for: .normal)
        pricingButton.titleLabel?.font = .preferredFont(for: .headline, weight: .bold)
        pricingButton.backgroundColor = .primary
        pricingButton.titleColor = .white
        pricingButton.layer.cornerRadius = 14
        pricingButton.accessibilityIdentifier = "onboarding.packs.pro.pricing"
        pricingButton.addTarget(self, action: #selector(seePricingTapped), for: .touchUpInside)
        pricingButton.heightAnchor.constraint(equalToConstant: 52).isActive = true

        let backButton = UIButton(type: .system)
        backButton.setTitle(NSLocalizedString("‹ Back to packs", comment: "Onboarding Pro pages ghost button returning to the pack list"), for: .normal)
        backButton.titleLabel?.font = .preferredFont(forTextStyle: .subheadline)
        backButton.accessibilityIdentifier = "onboarding.packs.back"
        backButton.addTarget(self, action: #selector(backToListTapped), for: .touchUpInside)

        let stack = UIStackView(arrangedSubviews: [headlineLabel, subtitleLabel, benefitsStack, pricingButton, backButton])
        stack.axis = .vertical
        stack.spacing = 16
        stack.setCustomSpacing(24, after: subtitleLabel)
        stack.setCustomSpacing(28, after: benefitsStack)
        return stack
    }

    private static func makeBenefitRow(icon: String, text: String) -> UIView {
        let iconView = UIImageView(image: UIImage(systemName: icon))
        iconView.tintColor = .primary
        iconView.contentMode = .scaleAspectFit
        iconView.translatesAutoresizingMaskIntoConstraints = false
        iconView.widthAnchor.constraint(equalToConstant: 28).isActive = true
        iconView.heightAnchor.constraint(equalToConstant: 24).isActive = true

        let label = UILabel()
        label.text = text
        label.font = .preferredFont(forTextStyle: .body)
        label.numberOfLines = 0
        label.adjustsFontForContentSizeCategory = true

        let row = UIStackView(arrangedSubviews: [iconView, label])
        row.axis = .horizontal
        row.spacing = 12
        row.alignment = .center
        return row
    }

    // MARK: Pro page 2 — direct purchase (+ timed-sale experiment)

    private func buildProPurchaseStack() -> UIStackView {
        let headlineLabel = UILabel()
        headlineLabel.font = .preferredFont(for: .title1, weight: .bold)
        headlineLabel.textAlignment = .center
        headlineLabel.numberOfLines = 0
        headlineLabel.adjustsFontForContentSizeCategory = true

        var arranged: [UIView] = [headlineLabel]

        if Monetization.isProEntitled {
            headlineLabel.text = NSLocalizedString("You're all set.", comment: "Onboarding Pro purchase page headline once Pro is owned")
            let bodyLabel = UILabel()
            bodyLabel.text = NSLocalizedString("Everything is unlocked — every pack, every theme, the custom keyboard.", comment: "Onboarding Pro purchase page body once Pro is owned")
            bodyLabel.font = .preferredFont(forTextStyle: .body)
            bodyLabel.textColor = .secondaryLabel
            bodyLabel.textAlignment = .center
            bodyLabel.numberOfLines = 0
            arranged.append(bodyLabel)
        } else {
            headlineLabel.text = NSLocalizedString("Get NumPad Pro", comment: "Onboarding Pro purchase page headline")

            let sale = currentSaleState()
            let regularPrice = StoreManager.shared.proProduct?.displayPrice ?? "$11.99"

            let priceLabel = UILabel()
            priceLabel.textAlignment = .center
            priceLabel.numberOfLines = 0
            priceLabel.adjustsFontForContentSizeCategory = true

            let buyButton = UIButton(type: .system)
            buyButton.titleLabel?.font = .preferredFont(for: .headline, weight: .bold)
            buyButton.backgroundColor = .primary
            buyButton.titleColor = .white
            buyButton.layer.cornerRadius = 14
            buyButton.accessibilityIdentifier = "onboarding.packs.pro.buy"
            buyButton.heightAnchor.constraint(equalToConstant: 52).isActive = true

            if sale.active, let saleProduct = StoreManager.shared.proSaleProduct {
                // Struck regular price + the sale price, plus a LIVE countdown — the window is
                // real (stamped once at first sight, never reset; see OnboardingProSale).
                let struck = NSMutableAttributedString(string: regularPrice, attributes: [
                    .font: UIFont.preferredFont(forTextStyle: .title3),
                    .foregroundColor: UIColor.secondaryLabel,
                    .strikethroughStyle: NSUnderlineStyle.single.rawValue
                ])
                struck.append(NSAttributedString(string: "  " + saleProduct.displayPrice, attributes: [
                    .font: UIFont.preferredFont(for: .title2, weight: .bold),
                    .foregroundColor: UIColor.label
                ]))
                priceLabel.attributedText = struck

                let countdownLabel = UILabel()
                countdownLabel.font = .preferredFont(for: .subheadline, weight: .semibold)
                countdownLabel.textColor = .primary
                countdownLabel.textAlignment = .center
                countdownLabel.accessibilityIdentifier = "onboarding.packs.pro.countdown"
                countdownLabel.text = Self.countdownLine(remainingSeconds: sale.remainingSeconds)
                saleCountdownLabel = countdownLabel

                buyButton.setTitle(String(format: NSLocalizedString("Get Pro — %@", comment: "Onboarding Pro purchase CTA; placeholder is the localized price"), saleProduct.displayPrice), for: .normal)
                buyButton.addAction(UIAction { [weak self] _ in self?.purchasePro(saleProduct) }, for: .touchUpInside)

                arranged.append(contentsOf: [priceLabel, countdownLabel, buyButton])
                startSaleTimer()
            } else {
                priceLabel.text = String(format: NSLocalizedString("%@ — once, forever.", comment: "Onboarding Pro purchase page price line; placeholder is the localized price"), regularPrice)
                priceLabel.font = .preferredFont(for: .title2, weight: .bold)

                buyButton.setTitle(String(format: NSLocalizedString("Get Pro — %@", comment: "Onboarding Pro purchase CTA; placeholder is the localized price"), regularPrice), for: .normal)
                buyButton.addAction(UIAction { [weak self] _ in self?.purchasePro(StoreManager.shared.proProduct) }, for: .touchUpInside)

                arranged.append(contentsOf: [priceLabel, buyButton])
            }

            let restoreNote = UILabel()
            restoreNote.text = NSLocalizedString("Family Sharing enabled · restore anytime from the Store screen.", comment: "Onboarding Pro purchase page footnote")
            restoreNote.font = .preferredFont(forTextStyle: .footnote)
            restoreNote.textColor = .tertiaryLabel
            restoreNote.textAlignment = .center
            restoreNote.numberOfLines = 0
            arranged.append(restoreNote)
        }

        let backButton = UIButton(type: .system)
        backButton.setTitle(NSLocalizedString("‹ Back", comment: "Onboarding Pro purchase page ghost button returning to the Pro description"), for: .normal)
        backButton.titleLabel?.font = .preferredFont(forTextStyle: .subheadline)
        backButton.accessibilityIdentifier = "onboarding.packs.pro.back"
        backButton.addTarget(self, action: #selector(backToProDescriptionTapped), for: .touchUpInside)
        arranged.append(backButton)

        let stack = UIStackView(arrangedSubviews: arranged)
        stack.axis = .vertical
        stack.spacing = 16
        stack.setCustomSpacing(24, after: headlineLabel)
        return stack
    }

    private static func countdownLine(remainingSeconds: Int) -> String {
        String(format: NSLocalizedString("Sale ends in %@", comment: "Onboarding Pro purchase page live countdown; placeholder is mm:ss remaining"),
               OnboardingProSale.countdownText(remainingSeconds: remainingSeconds))
    }

    // MARK: Timed sale plumbing

    private var saleFirstSeen: Date? {
        get { UserDefaults.group.object(forKey: Constants.onboardingProSaleFirstSeen.rawValue) as? Date }
        set { UserDefaults.group.set(newValue, forKey: Constants.onboardingProSaleFirstSeen.rawValue) }
    }

    /// Reads the sale state, stamping `firstSeen` the first time an active offer is rendered —
    /// the countdown starts at first sight, and only ever counts down from there.
    private func currentSaleState() -> OnboardingProSale.State {
        let rc = RemoteConfigManager.shared
        let state = OnboardingProSale.state(enabled: rc.onboardingProSaleEnabled,
                                            productAvailable: StoreManager.shared.proSaleProduct != nil,
                                            firstSeen: saleFirstSeen,
                                            windowMinutes: rc.onboardingProSaleMinutes,
                                            now: Date())
        if state.active && saleFirstSeen == nil {
            saleFirstSeen = Date()
        }
        return state
    }

    private func startSaleTimer() {
        saleTimer?.invalidate()
        saleTimer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { [weak self] _ in
            guard let self = self else { return }
            let state = self.currentSaleState()
            if state.active {
                self.saleCountdownLabel?.text = Self.countdownLine(remainingSeconds: state.remainingSeconds)
            } else {
                // Window closed while on screen: honestly re-render at the regular price.
                self.showProPurchase(animated: false)
            }
        }
    }

    // MARK: Purchase (mirrors StoreViewController.buy's funnel, source = "onboarding")

    private func purchasePro(_ product: Product?) {
        guard !isPurchasing else { return }
        guard let product = product else {
            // Products not loaded (offline / App Store hiccup) — retry the load for next time and
            // point at the standing path rather than dead-ending the wizard.
            Task { await StoreManager.shared.loadProducts() }
            let alert = UIAlertController(
                title: NSLocalizedString("Couldn't reach the App Store", comment: "Onboarding Pro purchase failure alert title"),
                message: NSLocalizedString("Please try again in a moment — or buy Pro anytime from the Store screen.", comment: "Onboarding Pro purchase failure alert message"),
                preferredStyle: .alert)
            alert.addAction(UIAlertAction(title: NSLocalizedString("OK", comment: ""), style: .default))
            present(alert, animated: true)
            return
        }

        isPurchasing = true
        let productID = product.id
        Analytics.logEvent(name: "purchase_initiated", attributes: ["product_id": productID, "source": "onboarding"])
        Task { [weak self] in
            do {
                let outcome = try await StoreManager.shared.purchase(product)
                await MainActor.run {
                    guard let self = self else { return }
                    self.isPurchasing = false
                    switch outcome {
                    case .success:
                        Analytics.logEvent(name: "purchase_completed", attributes: ["product_id": productID, "source": "onboarding"])
                        // Re-render: the purchase page becomes the entitled "You're all set" state.
                        self.showProPurchase(animated: true)
                    case .userCancelled:
                        Analytics.logEvent(name: "purchase_cancelled", attributes: ["product_id": productID, "source": "onboarding"])
                    case .pending:
                        // Ask to Buy / SCA — entitlement arrives later via Transaction.updates.
                        let alert = UIAlertController(
                            title: NSLocalizedString("Waiting for approval", comment: "Onboarding Pro purchase pending (Ask to Buy) alert title"),
                            message: NSLocalizedString("This purchase needs approval. Everything unlocks automatically once it's approved.", comment: "Onboarding Pro purchase pending (Ask to Buy) alert message"),
                            preferredStyle: .alert)
                        alert.addAction(UIAlertAction(title: NSLocalizedString("OK", comment: ""), style: .default))
                        self.present(alert, animated: true)
                    }
                }
            } catch {
                await MainActor.run {
                    guard let self = self else { return }
                    self.isPurchasing = false
                    Analytics.logEvent(name: "purchase_failed", attributes: ["product_id": productID, "source": "onboarding"])
                    let alert = UIAlertController(
                        title: NSLocalizedString("Purchase didn't go through", comment: "Onboarding Pro purchase error alert title"),
                        message: NSLocalizedString("Nothing was charged. Please try again — or buy Pro anytime from the Store screen.", comment: "Onboarding Pro purchase error alert message"),
                        preferredStyle: .alert)
                    alert.addAction(UIAlertAction(title: NSLocalizedString("OK", comment: ""), style: .default))
                    self.present(alert, animated: true)
                }
            }
        }
    }

    // MARK: Shared pieces

    /// Continue always advances the wizard from the list state — rebuilt per swap, so exactly one
    /// element carries the identifier at a time.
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

    @objc private func proRowTapped() { showProDescription(animated: true) }
    @objc private func seePricingTapped() { showProPurchase(animated: true) }
    @objc private func backToListTapped() { showList(animated: true) }
    @objc private func backToProDescriptionTapped() { showProDescription(animated: true) }
    @objc private func continueTapped() { onContinue?() }
}

// MARK: - Accordion row

/// One accordion entry: a tappable header (emoji · name · price · chevron) over a collapsible
/// body (the shared keyboard mock showing the pack's real row, then the example scenes and the
/// one-liner). The controller enforces "at most one expanded" and owns the shared mock.
private final class PackAccordionRow: UIView {
    var onToggle: (() -> Void)?

    private let showcase: OnboardingPackShowcase
    private let chevronView = UIImageView(image: UIImage(systemName: "chevron.down"))
    private let headerControl = OnboardingRowControl()
    private let bodyStack = UIStackView()
    private let mockSlot = UIStackView()
    private(set) var isExpanded = false

    init(showcase: OnboardingPackShowcase, priceText: String?) {
        self.showcase = showcase
        super.init(frame: .zero)
        backgroundColor = .secondarySystemBackground
        layer.cornerRadius = 14

        let emojiLabel = UILabel()
        emojiLabel.text = showcase.emoji
        emojiLabel.font = .systemFont(ofSize: 24)
        emojiLabel.setContentHuggingPriority(.required, for: .horizontal)
        emojiLabel.isAccessibilityElement = false

        let nameLabel = UILabel()
        nameLabel.text = showcase.pack.name
        nameLabel.font = .preferredFont(for: .body, weight: .semibold)
        nameLabel.numberOfLines = 0
        nameLabel.adjustsFontForContentSizeCategory = true
        nameLabel.isAccessibilityElement = false

        let priceLabel = UILabel()
        priceLabel.text = priceText
        priceLabel.font = .preferredFont(forTextStyle: .subheadline)
        priceLabel.textColor = .secondaryLabel
        priceLabel.setContentHuggingPriority(.required, for: .horizontal)
        priceLabel.isHidden = priceText == nil
        priceLabel.isAccessibilityElement = false

        chevronView.tintColor = .tertiaryLabel
        chevronView.contentMode = .scaleAspectFit
        chevronView.setContentHuggingPriority(.required, for: .horizontal)
        chevronView.isAccessibilityElement = false

        let headerRow = UIStackView(arrangedSubviews: [emojiLabel, nameLabel, priceLabel, chevronView])
        headerRow.axis = .horizontal
        headerRow.spacing = 10
        headerRow.alignment = .center
        headerRow.isLayoutMarginsRelativeArrangement = true
        headerRow.layoutMargins = UIEdgeInsets(top: 12, left: 12, bottom: 12, right: 12)
        headerRow.isUserInteractionEnabled = false
        headerRow.translatesAutoresizingMaskIntoConstraints = false
        headerControl.addSubview(headerRow)
        headerControl.translatesAutoresizingMaskIntoConstraints = false
        headerControl.addTarget(self, action: #selector(headerTapped), for: .touchUpInside)

        // Body: mock slot on top (the controller's shared mock lands here on expand), then the
        // scenes, then the one-liner — hidden until expanded.
        mockSlot.axis = .vertical
        bodyStack.axis = .vertical
        bodyStack.spacing = 10
        bodyStack.isLayoutMarginsRelativeArrangement = true
        bodyStack.layoutMargins = UIEdgeInsets(top: 0, left: 12, bottom: 12, right: 12)
        bodyStack.addArrangedSubview(mockSlot)
        for scene in showcase.scenes {
            bodyStack.addArrangedSubview(SceneCardView(scene: scene))
        }
        let taglineLabel = UILabel()
        taglineLabel.text = showcase.tagline
        taglineLabel.font = .preferredFont(forTextStyle: .footnote)
        taglineLabel.textColor = .secondaryLabel
        taglineLabel.textAlignment = .center
        taglineLabel.numberOfLines = 0
        taglineLabel.adjustsFontForContentSizeCategory = true
        bodyStack.addArrangedSubview(taglineLabel)
        bodyStack.isHidden = true
        bodyStack.alpha = 0
        bodyStack.accessibilityIdentifier = "onboarding.packs.body.\(showcase.pack.rawValue)"

        let column = UIStackView(arrangedSubviews: [headerControl, bodyStack])
        column.axis = .vertical
        column.translatesAutoresizingMaskIntoConstraints = false
        addSubview(column)
        NSLayoutConstraint.activate([
            headerRow.leadingAnchor.constraint(equalTo: headerControl.leadingAnchor),
            headerRow.trailingAnchor.constraint(equalTo: headerControl.trailingAnchor),
            headerRow.topAnchor.constraint(equalTo: headerControl.topAnchor),
            headerRow.bottomAnchor.constraint(equalTo: headerControl.bottomAnchor),
            column.leadingAnchor.constraint(equalTo: leadingAnchor),
            column.trailingAnchor.constraint(equalTo: trailingAnchor),
            column.topAnchor.constraint(equalTo: topAnchor),
            column.bottomAnchor.constraint(equalTo: bottomAnchor)
        ])

        headerControl.isAccessibilityElement = true
        headerControl.accessibilityIdentifier = "onboarding.packs.row.\(showcase.pack.rawValue)"
        refreshHeaderAccessibility(priceText: priceText)
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    /// Adopts the controller's shared keyboard mock into this row's body.
    func installMock(_ mock: OnboardingKeyboardMockView) {
        mock.removeFromSuperview()
        mock.translatesAutoresizingMaskIntoConstraints = false
        mockSlot.arrangedSubviews.forEach { $0.removeFromSuperview() }
        mockSlot.addArrangedSubview(mock)
    }

    func setExpanded(_ expanded: Bool, animated: Bool) {
        guard expanded != isExpanded else { return }
        isExpanded = expanded

        let apply = {
            self.bodyStack.isHidden = !expanded
            self.bodyStack.alpha = expanded ? 1 : 0
            self.chevronView.transform = expanded ? CGAffineTransform(rotationAngle: .pi) : .identity
        }
        refreshHeaderAccessibility(priceText: nil)

        guard animated else {
            apply()
            return
        }
        // The isHidden toggle inside the animation block is the same stack-reveal spring the
        // finish build-up's stage 2 uses — siblings ease around the growing/shrinking body.
        UIView.animate(withDuration: 0.4, delay: 0, usingSpringWithDamping: 0.85, initialSpringVelocity: 0.3, options: [], animations: {
            apply()
            self.superview?.superview?.layoutIfNeeded()
        })
    }

    private func refreshHeaderAccessibility(priceText: String?) {
        var label = showcase.pack.name
        if let priceText = priceText {
            label += ", " + priceText
        }
        headerControl.accessibilityLabel = label
        headerControl.accessibilityHint = isExpanded
            ? NSLocalizedString("Collapses the pack demo.", comment: "Accessibility hint for an expanded onboarding pack accordion row")
            : NSLocalizedString("Shows the pack's keys and examples.", comment: "Accessibility hint for a collapsed onboarding pack accordion row")
        headerControl.accessibilityTraits = .button
    }

    @objc private func headerTapped() {
        onToggle?()
    }
}

/// Minimal UIControl with the shared touch-feedback the old grid cards had (dim on touch).
private final class OnboardingRowControl: UIControl {
    override init(frame: CGRect) {
        super.init(frame: frame)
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
