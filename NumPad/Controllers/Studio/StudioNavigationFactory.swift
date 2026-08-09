//
//  StudioNavigationFactory.swift
//  NumPad
//

import UIKit

enum StudioNavigationFactory {
    static func makePhoneShell() -> StudioTabBarController {
        let keyboard = navigation(
            root: KeyboardStudioViewController(),
            title: NSLocalizedString("Keyboard", comment: "Keyboard Studio tab title"),
            symbol: "keyboard",
            accessibilityIdentifier: "studio.tab.keyboard"
        )
        let features = navigation(
            root: FeaturesStudioViewController(),
            title: NSLocalizedString("Features", comment: "Keyboard Studio tab title"),
            symbol: "square.grid.2x2",
            accessibilityIdentifier: "studio.tab.features"
        )
        let help = navigation(
            root: HelpStudioViewController(),
            title: NSLocalizedString("Help", comment: "Keyboard Studio tab title"),
            symbol: "questionmark.circle",
            accessibilityIdentifier: "studio.tab.help"
        )

        let shell = StudioTabBarController()
        shell.viewControllers = [keyboard, features, help]
        shell.selectedIndex = 0
        return shell
    }

    static func makeAdvancedNavigationController() -> UINavigationController {
        let navigation = UINavigationController(rootViewController: AdvancedStudioViewController())
        navigation.modalPresentationStyle = .pageSheet
        return navigation
    }

    private static func navigation(
        root: UIViewController,
        title: String,
        symbol: String,
        accessibilityIdentifier: String
    ) -> UINavigationController {
        let navigation = UINavigationController(rootViewController: root)
        // Each tab's navigation controller is itself a descendant of the outer shell navigation
        // controller, so it must opt in too — otherwise it re-shows the outer bar (see
        // StudioTabBarController). This hides the *outer* bar, never this controller's own.
        navigation.interactiveNavigationBarHidden = true
        navigation.tabBarItem = UITabBarItem(
            title: title,
            image: UIImage(systemName: symbol),
            selectedImage: UIImage(systemName: symbol + ".fill")
        )
        navigation.tabBarItem.accessibilityIdentifier = accessibilityIdentifier
        return navigation
    }
}

/// Small common scroll layout for the first Studio surfaces. It deliberately contains no settings
/// state: concrete controllers route to the established feature controllers that own it.
class StudioScreenViewController: UIViewController {
    let palette: StudioPalette
    let scrollView = UIScrollView()
    let contentStack = UIStackView()

    /// Opaque strip above the scroll view that holds a pinned live preview, so the change a person
    /// just made stays visible while they scroll the controls that made it. Empty (and zero-height)
    /// on screens that never call `setStickyHeader(_:)`.
    private let stickyHeaderContainer = UIView()
    private let stickyHeaderStack = UIStackView()
    private let stickyHeaderDivider = UIView()

    /// The pinned view, when one is installed. Exposed for tests asserting placement.
    private(set) var stickyHeaderView: UIView?

    /// Ceiling on the pinned preview so it can never swallow the controls beneath it. The preview
    /// renders into whatever height it is given, so clamping shrinks it rather than clipping it.
    private static let stickyHeaderMaxHeightFraction: CGFloat = 0.34

    init(palette: StudioPalette = .standard) {
        self.palette = palette
        super.init(nibName: nil, bundle: nil)
    }

    required init?(coder: NSCoder) {
        palette = .standard
        super.init(coder: coder)
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = palette.surface

        stickyHeaderContainer.translatesAutoresizingMaskIntoConstraints = false
        stickyHeaderContainer.backgroundColor = palette.surface
        stickyHeaderContainer.accessibilityIdentifier = "studio.sticky-header"
        stickyHeaderContainer.isHidden = true
        view.addSubview(stickyHeaderContainer)

        stickyHeaderStack.axis = .vertical
        stickyHeaderStack.translatesAutoresizingMaskIntoConstraints = false
        stickyHeaderStack.isLayoutMarginsRelativeArrangement = true
        stickyHeaderStack.directionalLayoutMargins = NSDirectionalEdgeInsets(
            top: StudioMetrics.Spacing.m,
            leading: StudioMetrics.Spacing.m,
            bottom: StudioMetrics.Spacing.m,
            trailing: StudioMetrics.Spacing.m
        )
        stickyHeaderContainer.addSubview(stickyHeaderStack)

        stickyHeaderDivider.translatesAutoresizingMaskIntoConstraints = false
        stickyHeaderDivider.backgroundColor = palette.divider
        stickyHeaderContainer.addSubview(stickyHeaderDivider)

        scrollView.translatesAutoresizingMaskIntoConstraints = false
        scrollView.alwaysBounceVertical = true
        scrollView.accessibilityIdentifier = "studio.scroll"
        // NP-UX-1: tapping the page dismisses the in-app test keyboard. Non-blocking, so rows,
        // tiles and toggles underneath still receive their own taps.
        scrollView.addEndEditingTapGesture()
        view.addSubview(scrollView)

        contentStack.axis = .vertical
        contentStack.spacing = StudioMetrics.Spacing.xl
        contentStack.translatesAutoresizingMaskIntoConstraints = false
        contentStack.isLayoutMarginsRelativeArrangement = true
        contentStack.directionalLayoutMargins = NSDirectionalEdgeInsets(
            top: StudioMetrics.Spacing.xl,
            leading: StudioMetrics.Spacing.m,
            bottom: StudioMetrics.Spacing.xxl,
            trailing: StudioMetrics.Spacing.m
        )
        scrollView.addSubview(contentStack)

        NSLayoutConstraint.activate([
            stickyHeaderContainer.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor),
            stickyHeaderContainer.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            stickyHeaderContainer.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            stickyHeaderStack.topAnchor.constraint(equalTo: stickyHeaderContainer.topAnchor),
            stickyHeaderStack.leadingAnchor.constraint(equalTo: stickyHeaderContainer.leadingAnchor),
            stickyHeaderStack.trailingAnchor.constraint(equalTo: stickyHeaderContainer.trailingAnchor),
            stickyHeaderStack.bottomAnchor.constraint(equalTo: stickyHeaderContainer.bottomAnchor),
            stickyHeaderDivider.leadingAnchor.constraint(equalTo: stickyHeaderContainer.leadingAnchor),
            stickyHeaderDivider.trailingAnchor.constraint(equalTo: stickyHeaderContainer.trailingAnchor),
            stickyHeaderDivider.bottomAnchor.constraint(equalTo: stickyHeaderContainer.bottomAnchor),
            stickyHeaderDivider.heightAnchor.constraint(equalToConstant: StudioMetrics.Size.hairline(for: traitCollection)),

            scrollView.topAnchor.constraint(equalTo: stickyHeaderContainer.bottomAnchor),
            scrollView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            scrollView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            scrollView.bottomAnchor.constraint(equalTo: view.bottomAnchor),
            contentStack.topAnchor.constraint(equalTo: scrollView.contentLayoutGuide.topAnchor),
            contentStack.leadingAnchor.constraint(equalTo: scrollView.contentLayoutGuide.leadingAnchor),
            contentStack.trailingAnchor.constraint(equalTo: scrollView.contentLayoutGuide.trailingAnchor),
            contentStack.bottomAnchor.constraint(equalTo: scrollView.contentLayoutGuide.bottomAnchor),
            contentStack.widthAnchor.constraint(equalTo: scrollView.frameLayoutGuide.widthAnchor)
        ])
    }

    /// Pins `header` above the scrolling controls.
    ///
    /// Keyboard *edit* screens use this for the live preview: the whole point of these screens is to
    /// change how the keyboard looks, so the preview has to stay on screen while the controls that
    /// drive it scroll underneath. Call from `viewDidLoad` instead of adding to `contentStack`.
    func setStickyHeader(_ header: UIView) {
        stickyHeaderView.map {
            stickyHeaderStack.removeArrangedSubview($0)
            $0.removeFromSuperview()
        }
        stickyHeaderView = header
        stickyHeaderStack.addArrangedSubview(header)
        stickyHeaderContainer.isHidden = false
        // The preview marks itself as one element and hides its key subviews, which leaves it
        // unpublished once it sits inside this plain container/stack rather than the scroll view.
        // Naming it explicitly keeps it addressable to VoiceOver — and to UI tests.
        stickyHeaderContainer.accessibilityElements = [header]

        let cap = header.heightAnchor.constraint(
            lessThanOrEqualTo: view.heightAnchor,
            multiplier: Self.stickyHeaderMaxHeightFraction
        )
        // Below required so it loses to the preview's own intrinsic height on tall screens rather
        // than producing an unsatisfiable layout.
        cap.priority = .defaultHigh
        cap.isActive = true
    }

    /// Builds a titled card of rows.
    ///
    /// `footnote` renders under the card in the same muted style a grouped table footer used, so
    /// screens converted to the Studio chrome keep the trailing explanations they already had
    /// rather than dropping them on the floor.
    func addSection(title: String, rows: [StudioRowView], footnote: String? = nil) {
        let section = UIStackView()
        section.axis = .vertical
        section.spacing = StudioMetrics.Spacing.s
        section.translatesAutoresizingMaskIntoConstraints = false
        section.addArrangedSubview(StudioSectionLabel(text: title, palette: palette))

        let card = StudioCard(palette: palette, surface: .elevated, elevation: .flat)
        card.contentSpacing = 0
        for (index, row) in rows.enumerated() {
            card.addArrangedSubview(row)
            if index < rows.count - 1 { card.addArrangedSubview(card.makeDivider()) }
        }
        section.addArrangedSubview(card)
        if let footnote { section.addArrangedSubview(makeFootnoteLabel(footnote)) }
        contentStack.addArrangedSubview(section)
    }

    /// Muted trailing explanation, matching the weight of a grouped-table section footer.
    func makeFootnoteLabel(_ text: String) -> UILabel {
        let label = UILabel()
        label.numberOfLines = 0
        label.text = text
        StudioTypography.apply(.footnote, to: label, color: palette.textSecondary)
        label.translatesAutoresizingMaskIntoConstraints = false
        return label
    }

    func removeContent() {
        contentStack.arrangedSubviews.forEach {
            contentStack.removeArrangedSubview($0)
            $0.removeFromSuperview()
        }
    }

    func studioRow(
        title: String,
        subtitle: String,
        symbol: String,
        action: @escaping () -> Void
    ) -> StudioRowView {
        let row = StudioRowView(
            title: title,
            subtitle: subtitle,
            symbolName: symbol,
            accessory: .disclosure,
            palette: palette
        )
        row.onTap = action
        return row
    }
}
