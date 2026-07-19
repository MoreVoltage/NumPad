//
//  OnboardingEnableViewController.swift
//  NumPad
//
//  Step 4 of onboarding — the one make-or-break step (plan
//  docs/plans/2026-07-16-onboarding-spectacle-plan.md §3 step 4 / §5): an animated miniature
//  Settings walkthrough loop, the "Open Settings" deep link, live enablement detection on
//  foreground (`Keyboard.isKeyboardEnabled`), and a "no-luck" recovery ladder that steps up the
//  help shown (walkthrough -> numbered steps -> full guide) each time the user returns from
//  Settings without having enabled the keyboard. The ladder's pure logic lives in
//  `OnboardingEnableStep.presentation(afterUnenabledReturns:)`.
//

import UIKit

final class OnboardingEnableViewController: UIViewController {
    /// Fired once the keyboard is detected enabled and the success celebration has settled.
    var onEnabled: (() -> Void)?
    /// Fired when the user taps "I'll do this later". Deferring must NOT be treated as enablement
    /// — this is a distinct callback so the container can advance the flow without the caller
    /// mistaking it for success (Home's Instructions row remains the standing recovery path).
    var onDeferred: (() -> Void)?
    /// Set by the container for the DEBUG replay route: the wizard is being reviewed on a
    /// device/simulator where the keyboard is usually ALREADY enabled, and auto-advancing would
    /// confetti straight past the very step the replay exists to show. With this set, the step
    /// just renders and waits — "I'll do this later" (or Skip) advances. Never set on the organic
    /// first-run flow, so the real auto-skip/celebration behavior is untouched.
    var suppressAutoAdvanceForReplay = false

    private let headlineLabel = UILabel()
    private let subLabel = UILabel()
    private let walkthroughCard = SettingsWalkthroughCardView()
    private let laddersStack = UIStackView()
    private let fullGuideStack = UIStackView()
    private let openSettingsButton = UIButton(type: .system)
    private let laterButton = UIButton(type: .system)
    private let accessFootnoteLabel = UILabel()
    private let confettiView = OnboardingConfettiView()

    private var didAdvance = false
    /// Set right before opening the Settings deep link; cleared the next time we check
    /// enablement. Only a foreground while this is `true` counts as a ladder "attempt" — a return
    /// with no preceding Settings tap (e.g. the user just switched apps and back) must not
    /// advance the ladder.
    private var awaitingSettingsReturn = false
    private var attempts = 0
    private var foregroundObserver: NSObjectProtocol?

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .systemBackground
        buildLayout()
        render(for: .walkthrough, announce: false)

        // Live-detect enablement on every foreground (covers the realistic flow: tap "Open
        // Settings", enable the keyboard there, come back). Also checked once immediately below
        // for the edge case where the keyboard is somehow already enabled the moment this step
        // loads (e.g. backup restore) — the existing pure auto-skip gate.
        foregroundObserver = NotificationCenter.default.addObserver(forName: UIApplication.didBecomeActiveNotification, object: nil, queue: .main) { [weak self] _ in
            self?.checkEnablement()
        }
        checkEnablement()
    }

    deinit {
        if let observer = foregroundObserver {
            NotificationCenter.default.removeObserver(observer)
        }
    }

    /// Stops the walkthrough card's looping animation. This view controller is kept alive as a
    /// lazy child for the whole onboarding session (mirroring `OnboardingWowViewController`), and
    /// its own view-lifecycle callbacks are not reliably invoked when the container swaps
    /// children (see the comment in `OnboardingWowViewController.viewDidLoad`) — so the container
    /// should call this right before swapping away from this step, the same way it already calls
    /// `OnboardingWowViewController.stop()`. Also called internally on both exit paths (success
    /// and deferral) so the loop never keeps ticking off-screen even if the container doesn't.
    func stop() {
        walkthroughCard.stopAnimating()
    }

    private func buildLayout() {
        headlineLabel.font = .preferredFont(for: .title1, weight: .bold)
        headlineLabel.textAlignment = .center
        headlineLabel.numberOfLines = 0

        subLabel.font = .preferredFont(forTextStyle: .body)
        subLabel.textColor = .secondaryLabel
        subLabel.textAlignment = .center
        subLabel.numberOfLines = 0

        walkthroughCard.translatesAutoresizingMaskIntoConstraints = false

        laddersStack.axis = .vertical
        laddersStack.spacing = 14
        for (index, text) in [String.instructionsItem1, String.instructionsItem2, String.instructionsItem3].enumerated() {
            laddersStack.addArrangedSubview(makeNumberedStepRow(number: index + 1, text: text))
        }

        fullGuideStack.axis = .vertical
        fullGuideStack.spacing = 18
        fullGuideStack.addArrangedSubview(buildFullGuideHeader())
        fullGuideStack.addArrangedSubview(buildFullGuideSteps())
        fullGuideStack.addArrangedSubview(buildFullGuideFooter())

        openSettingsButton.titleLabel?.font = .preferredFont(for: .headline, weight: .bold)
        openSettingsButton.titleLabel?.numberOfLines = 0
        openSettingsButton.titleLabel?.textAlignment = .center
        openSettingsButton.backgroundColor = .primary
        openSettingsButton.titleColor = .white
        openSettingsButton.layer.cornerRadius = 14
        openSettingsButton.accessibilityIdentifier = "onboarding.enable.openSettings"
        openSettingsButton.addTarget(self, action: #selector(openSettingsTapped), for: .touchUpInside)

        laterButton.setTitle(NSLocalizedString("I'll do this later", comment: "Onboarding ENABLE step: quiet secondary button to defer enabling the keyboard and continue the flow"), for: .normal)
        laterButton.titleLabel?.font = .preferredFont(forTextStyle: .subheadline)
        laterButton.accessibilityIdentifier = "onboarding.enable.later"
        laterButton.addTarget(self, action: #selector(laterTapped), for: .touchUpInside)

        accessFootnoteLabel.text = NSLocalizedString("Bonus: flip \"Allow Full Access\" while you're there for haptics & clipboard history. Optional — everything else works without it.", comment: "Onboarding ENABLE step footnote about the optional Full Access toggle")
        accessFootnoteLabel.font = .preferredFont(forTextStyle: .footnote)
        accessFootnoteLabel.textColor = .tertiaryLabel
        accessFootnoteLabel.textAlignment = .center
        accessFootnoteLabel.numberOfLines = 0

        let mainStack = UIStackView(arrangedSubviews: [headlineLabel, subLabel, walkthroughCard, laddersStack, fullGuideStack, openSettingsButton, laterButton, accessFootnoteLabel])
        mainStack.axis = .vertical
        mainStack.spacing = 20
        mainStack.setCustomSpacing(28, after: subLabel)
        mainStack.setCustomSpacing(28, after: walkthroughCard)
        mainStack.setCustomSpacing(28, after: laddersStack)
        mainStack.setCustomSpacing(28, after: fullGuideStack)
        mainStack.isLayoutMarginsRelativeArrangement = true
        mainStack.layoutMargins = UIEdgeInsets(top: 72, left: 32, bottom: 32, right: 32)
        mainStack.translatesAutoresizingMaskIntoConstraints = false

        let scrollView = UIScrollView()
        scrollView.alwaysBounceVertical = true
        scrollView.translatesAutoresizingMaskIntoConstraints = false
        scrollView.addSubview(mainStack)
        view.addSubview(scrollView)

        confettiView.alpha = 0
        confettiView.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(confettiView)

        NSLayoutConstraint.activate([
            scrollView.leadingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.leadingAnchor),
            scrollView.trailingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.trailingAnchor),
            scrollView.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor),
            scrollView.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor),

            mainStack.leadingAnchor.constraint(equalTo: scrollView.contentLayoutGuide.leadingAnchor),
            mainStack.trailingAnchor.constraint(equalTo: scrollView.contentLayoutGuide.trailingAnchor),
            mainStack.topAnchor.constraint(equalTo: scrollView.contentLayoutGuide.topAnchor),
            mainStack.bottomAnchor.constraint(equalTo: scrollView.contentLayoutGuide.bottomAnchor),
            mainStack.widthAnchor.constraint(equalTo: scrollView.frameLayoutGuide.widthAnchor),

            openSettingsButton.heightAnchor.constraint(equalToConstant: 52),

            confettiView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            confettiView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            confettiView.topAnchor.constraint(equalTo: view.topAnchor),
            confettiView.bottomAnchor.constraint(equalTo: view.bottomAnchor)
        ])
    }

    /// The full instructions content (header, numbered steps, footer) rendered inline for the
    /// `.fullGuide` ladder rung — the same copy `InstructionsViewController` shows, but inlined
    /// here rather than pushed, per the design contract.
    private func buildFullGuideHeader() -> UIView {
        let label = UILabel()
        label.text = .instructionsHeader
        label.font = .preferredFont(forTextStyle: .subheadline)
        label.textColor = .secondaryLabel
        label.textAlignment = .center
        label.numberOfLines = 0
        return label
    }

    private func buildFullGuideSteps() -> UIView {
        let stack = UIStackView()
        stack.axis = .vertical
        stack.spacing = 14
        for (index, text) in [String.instructionsItem1, String.instructionsItem2, String.instructionsItem3].enumerated() {
            stack.addArrangedSubview(makeNumberedStepRow(number: index + 1, text: text))
        }
        return stack
    }

    private func buildFullGuideFooter() -> UIView {
        let label = UILabel()
        label.text = .instructionsFooter
        label.font = .preferredFont(forTextStyle: .footnote)
        label.textColor = .tertiaryLabel
        label.textAlignment = .center
        label.numberOfLines = 0
        return label
    }

    /// Renders the given ladder rung. `announce` posts a VoiceOver layout-changed notification
    /// focused on the new headline — suppressed for the very first render (there's nothing to
    /// announce a change from yet).
    private func render(for presentation: OnboardingEnableStep.Presentation, announce: Bool = true) {
        switch presentation {
        case .walkthrough:
            headlineLabel.text = NSLocalizedString("One switch to flip.", comment: "Onboarding ENABLE step headline, shown on first visit")
            subLabel.text = NSLocalizedString("iOS keyboards live in Settings. Two taps and you're right back.", comment: "Onboarding ENABLE step subheadline, shown on first visit")
            subLabel.isHidden = false
            walkthroughCard.isHidden = false
            walkthroughCard.startAnimating()
            laddersStack.isHidden = true
            fullGuideStack.isHidden = true
            openSettingsButton.setTitle(NSLocalizedString("Open Settings", comment: "Onboarding ENABLE step primary button title, shown on first visit"), for: .normal)

        case .numberedSteps, .fullGuide:
            headlineLabel.text = NSLocalizedString("Almost — here's the exact path.", comment: "Onboarding ENABLE step headline after the user has returned from Settings without enabling the keyboard")
            subLabel.isHidden = true
            walkthroughCard.isHidden = true
            walkthroughCard.stopAnimating()
            laddersStack.isHidden = presentation != .numberedSteps
            fullGuideStack.isHidden = presentation != .fullGuide
            openSettingsButton.setTitle(NSLocalizedString("Try again", comment: "Onboarding ENABLE step primary button title after the user has returned from Settings without enabling the keyboard"), for: .normal)
        }

        if announce {
            UIAccessibility.post(notification: .layoutChanged, argument: headlineLabel)
        }
    }

    private func checkEnablement() {
        guard !didAdvance, !suppressAutoAdvanceForReplay else { return }

        if OnboardingEnableStep.shouldAutoAdvance(keyboardEnabled: Keyboard.isKeyboardEnabled, alreadyAdvanced: didAdvance) {
            celebrateAndAdvance()
            return
        }

        // Not enabled — only a foreground that followed an explicit Settings tap advances the
        // ladder (see `awaitingSettingsReturn`'s doc comment).
        guard awaitingSettingsReturn else { return }
        awaitingSettingsReturn = false
        attempts += 1
        Analytics.logEvent(name: "onboarding_enable_result", attributes: ["result": "returned_unenabled", "attempts": attempts])
        render(for: OnboardingEnableStep.presentation(afterUnenabledReturns: attempts))
    }

    private func celebrateAndAdvance() {
        didAdvance = true
        stop()

        headlineLabel.text = NSLocalizedString("You're in!", comment: "Onboarding ENABLE step success headline shown once the keyboard is detected as enabled")
        subLabel.text = NSLocalizedString("NumPad is ready everywhere you type.", comment: "Onboarding ENABLE step success body shown once the keyboard is detected as enabled")
        subLabel.isHidden = false
        walkthroughCard.isHidden = true
        laddersStack.isHidden = true
        fullGuideStack.isHidden = true
        openSettingsButton.isHidden = true
        laterButton.isHidden = true
        accessFootnoteLabel.isHidden = true
        UIAccessibility.post(notification: .layoutChanged, argument: headlineLabel)

        Analytics.logEvent(name: "onboarding_enable_result", attributes: ["result": "enabled", "attempts": attempts])

        confettiView.alpha = 1
        confettiView.play { [weak self] in
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                self?.onEnabled?()
            }
        }
    }

    @objc private func openSettingsTapped() {
        guard let url = URL.keyboard else { return }
        // Flag only when the open actually happens — a failed open with the flag set would make
        // the next didBecomeActive (e.g. dismissing Notification Center) count as a "returned
        // from Settings unenabled" attempt, escalating the ladder spuriously.
        UIApplication.shared.open(url) { [weak self] success in
            guard success else { return }
            self?.awaitingSettingsReturn = true
        }
        Analytics.logEvent(name: "settings")
    }

    @objc private func laterTapped() {
        stop()
        Analytics.logEvent(name: "onboarding_enable_result", attributes: ["result": "deferred", "attempts": attempts])
        onDeferred?()
    }
}

// MARK: - Numbered step row (shared by the ladder's numbered-steps and full-guide rungs)

/// A single "1 2 3" step row with a blue circular number badge, replacing the icon used by
/// `SettingsWalkthroughCardView`'s static fallback — the ladder's slowed-down, more explicit
/// presentation once the animated walkthrough alone hasn't gotten the user there.
private func makeNumberedStepRow(number: Int, text: String) -> UIView {
    let badge = UILabel()
    badge.text = "\(number)"
    badge.font = .preferredFont(for: .subheadline, weight: .bold)
    badge.textColor = .white
    badge.backgroundColor = .primary
    badge.textAlignment = .center
    badge.layer.cornerRadius = 12
    badge.layer.masksToBounds = true
    badge.translatesAutoresizingMaskIntoConstraints = false
    badge.isAccessibilityElement = false
    NSLayoutConstraint.activate([
        badge.widthAnchor.constraint(equalToConstant: 24),
        badge.heightAnchor.constraint(equalToConstant: 24)
    ])

    let label = UILabel()
    label.text = text
    label.font = .preferredFont(forTextStyle: .subheadline)
    label.numberOfLines = 0
    label.isAccessibilityElement = false

    let row = UIStackView(arrangedSubviews: [badge, label])
    row.axis = .horizontal
    row.spacing = 12
    row.alignment = .center
    row.isAccessibilityElement = true
    row.accessibilityLabel = String(format: NSLocalizedString("Step %d: %@", comment: "VoiceOver label for a numbered step row in the onboarding ENABLE step's recovery ladder; first placeholder is the step number, second is the step text"), number, text)
    return row
}

// MARK: - SettingsWalkthroughCardView

/// A stylized miniature Settings list — "⚙️ General › Keyboard", "Keyboards", "Add New
/// Keyboard…", "NumPad ✓" — with a looping tap-indicator animation (~6s cycle: 4 rows × 1.5s)
/// highlighting each row in sequence, so the ENABLE step's one hard ask gets shown, not just
/// described. Reduce Motion collapses this to the original static icon+text instruction rows.
///
/// Uses the same "bump a generation counter" invalidation pattern as `OnboardingKeyboardMockView`
/// (rather than `Timer`/`CAAnimation` bookkeeping): every recursive `asyncAfter` step captures
/// `[weak self]` and re-checks its captured generation before doing anything, so a `stopAnimating()`
/// call (or the view simply being deallocated) makes any in-flight step a silent no-op.
private final class SettingsWalkthroughCardView: UIView {
    private static let rowTexts: [String] = [
        NSLocalizedString("⚙️ General › Keyboard", comment: "Onboarding ENABLE step walkthrough animation row 1 of 4: navigating to General > Keyboard in Settings"),
        NSLocalizedString("Keyboards", comment: "Onboarding ENABLE step walkthrough animation row 2 of 4: the Keyboards list in Settings"),
        NSLocalizedString("Add New Keyboard…", comment: "Onboarding ENABLE step walkthrough animation row 3 of 4: the Add New Keyboard button in Settings"),
        NSLocalizedString("NumPad ✓", comment: "Onboarding ENABLE step walkthrough animation row 4 of 4: NumPad turned on in the keyboards list")
    ]
    private static let animatedDescription = NSLocalizedString("Animated walkthrough: tapping through Settings, General, Keyboard, then Keyboards, then Add New Keyboard, then turning on NumPad.", comment: "VoiceOver description of the ENABLE step's animated Settings walkthrough loop, announced in place of the animation itself")

    private static let rowHeight: CGFloat = 44
    private static let dividerHeight: CGFloat = 0.5
    private static let perRowDuration: TimeInterval = 1.5

    private static func rowCenterY(for index: Int) -> CGFloat {
        CGFloat(index) * (rowHeight + dividerHeight) + rowHeight / 2
    }

    private let animatedContainer = UIView()
    private let staticFallbackStack = UIStackView()
    private let tapIndicator = UIView()
    private var tapIndicatorCenterY: NSLayoutConstraint!
    private var rowContainers: [UIView] = []

    /// Bumped on every start/stop so in-flight `asyncAfter` steps from a previous run can
    /// recognize they're stale and quietly stop rescheduling.
    private var generation = 0

    override init(frame: CGRect) {
        super.init(frame: frame)
        buildLayout()
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    private func buildLayout() {
        let rowsStack = UIStackView()
        rowsStack.axis = .vertical
        rowsStack.spacing = 0
        rowsStack.translatesAutoresizingMaskIntoConstraints = false

        for (index, text) in Self.rowTexts.enumerated() {
            let rowBackground = UIView()
            rowBackground.backgroundColor = .clear
            rowBackground.translatesAutoresizingMaskIntoConstraints = false
            rowBackground.heightAnchor.constraint(equalToConstant: Self.rowHeight).isActive = true

            let label = UILabel()
            label.text = text
            label.font = .preferredFont(forTextStyle: .body)
            label.isAccessibilityElement = false
            label.translatesAutoresizingMaskIntoConstraints = false
            rowBackground.addSubview(label)
            NSLayoutConstraint.activate([
                label.leadingAnchor.constraint(equalTo: rowBackground.leadingAnchor, constant: 16),
                label.trailingAnchor.constraint(equalTo: rowBackground.trailingAnchor, constant: -16),
                label.centerYAnchor.constraint(equalTo: rowBackground.centerYAnchor)
            ])

            rowContainers.append(rowBackground)
            rowsStack.addArrangedSubview(rowBackground)

            if index < Self.rowTexts.count - 1 {
                let divider = UIView()
                divider.backgroundColor = .separator
                divider.translatesAutoresizingMaskIntoConstraints = false
                divider.heightAnchor.constraint(equalToConstant: Self.dividerHeight).isActive = true
                rowsStack.addArrangedSubview(divider)
            }
        }

        tapIndicator.backgroundColor = UIColor.primary.withAlphaComponent(0.35)
        tapIndicator.layer.cornerRadius = 14
        tapIndicator.alpha = 0
        tapIndicator.isUserInteractionEnabled = false
        tapIndicator.isAccessibilityElement = false
        tapIndicator.translatesAutoresizingMaskIntoConstraints = false

        animatedContainer.backgroundColor = .secondarySystemBackground
        animatedContainer.layer.cornerRadius = 14
        animatedContainer.layer.masksToBounds = true
        animatedContainer.translatesAutoresizingMaskIntoConstraints = false
        animatedContainer.addSubview(rowsStack)
        animatedContainer.addSubview(tapIndicator)

        tapIndicatorCenterY = tapIndicator.centerYAnchor.constraint(equalTo: animatedContainer.topAnchor, constant: Self.rowCenterY(for: 0))

        NSLayoutConstraint.activate([
            rowsStack.leadingAnchor.constraint(equalTo: animatedContainer.leadingAnchor),
            rowsStack.trailingAnchor.constraint(equalTo: animatedContainer.trailingAnchor),
            rowsStack.topAnchor.constraint(equalTo: animatedContainer.topAnchor),
            rowsStack.bottomAnchor.constraint(equalTo: animatedContainer.bottomAnchor),

            tapIndicator.widthAnchor.constraint(equalToConstant: 28),
            tapIndicator.heightAnchor.constraint(equalToConstant: 28),
            tapIndicator.trailingAnchor.constraint(equalTo: animatedContainer.trailingAnchor, constant: -14),
            tapIndicatorCenterY
        ])

        staticFallbackStack.axis = .vertical
        staticFallbackStack.spacing = 14
        staticFallbackStack.translatesAutoresizingMaskIntoConstraints = false
        for (imageName, text) in [("tap", String.instructionsItem1), ("tap", String.instructionsItem2), ("switch", String.instructionsItem3)] {
            staticFallbackStack.addArrangedSubview(Self.makeIconStepRow(imageName: imageName, text: text))
        }

        // A `UIStackView` wrapper so the hidden variant is automatically excluded from layout
        // (rather than both views fighting over this card's intrinsic size).
        let containerStack = UIStackView(arrangedSubviews: [animatedContainer, staticFallbackStack])
        containerStack.axis = .vertical
        containerStack.translatesAutoresizingMaskIntoConstraints = false
        addSubview(containerStack)

        NSLayoutConstraint.activate([
            containerStack.leadingAnchor.constraint(equalTo: leadingAnchor),
            containerStack.trailingAnchor.constraint(equalTo: trailingAnchor),
            containerStack.topAnchor.constraint(equalTo: topAnchor),
            containerStack.bottomAnchor.constraint(equalTo: bottomAnchor)
        ])

        animatedContainer.isHidden = true
        staticFallbackStack.isHidden = true
    }

    /// The original icon+text instruction row style (kept verbatim as the Reduce Motion fallback
    /// for this card, and for the equivalent static rows nowhere else in the file needs it).
    private static func makeIconStepRow(imageName: String, text: String) -> UIView {
        let imageView = UIImageView(image: UIImage(named: imageName))
        imageView.contentMode = .scaleAspectFit
        imageView.tintColor = .primary
        imageView.translatesAutoresizingMaskIntoConstraints = false
        imageView.isAccessibilityElement = false
        NSLayoutConstraint.activate([
            imageView.widthAnchor.constraint(equalToConstant: 28),
            imageView.heightAnchor.constraint(equalToConstant: 28)
        ])

        let label = UILabel()
        label.text = text
        label.font = .preferredFont(forTextStyle: .subheadline)
        label.numberOfLines = 0

        let row = UIStackView(arrangedSubviews: [imageView, label])
        row.axis = .horizontal
        row.spacing = 12
        row.alignment = .center
        return row
    }

    /// Starts (or restarts) the loop. Safe to call multiple times — bumps `generation` so any
    /// previously scheduled steps become no-ops. Reduce Motion swaps in the static fallback rows
    /// and skips the loop entirely, per Apple's accessibility guidance for non-essential motion.
    func startAnimating() {
        generation += 1
        let myGeneration = generation

        guard !Self.staticPresentationRequired else {
            animatedContainer.isHidden = true
            staticFallbackStack.isHidden = false
            isAccessibilityElement = false
            return
        }

        animatedContainer.isHidden = false
        staticFallbackStack.isHidden = true
        isAccessibilityElement = true
        accessibilityLabel = Self.animatedDescription
        accessibilityTraits = .updatesFrequently

        tapIndicator.alpha = 0
        tapIndicator.transform = .identity
        tapIndicatorCenterY.constant = Self.rowCenterY(for: 0)
        for container in rowContainers { container.backgroundColor = .clear }
        layoutIfNeeded()

        runLoop(generation: myGeneration, index: 0)
    }

    /// Stops the loop (any in-flight scheduled steps recognize the generation bump and bail).
    func stopAnimating() {
        generation += 1
    }

    /// Reduce Motion, or the `-calmOnboardingForUITest` launch argument — the forever-looping
    /// walkthrough keeps the app from ever going quiescent, which stalls XCUITest's element
    /// queries on some simulator runtimes (see `DebugDeepLinkRoute.shouldCalmOnboardingForUITest`).
    private static var staticPresentationRequired: Bool {
        if UIAccessibility.isReduceMotionEnabled { return true }
        #if DEBUG
        return DebugDeepLinkRoute.shouldCalmOnboardingForUITest
        #else
        return false
        #endif
    }

    private func runLoop(generation: Int, index: Int) {
        guard generation == self.generation else { return }
        highlightRow(at: index)
        DispatchQueue.main.asyncAfter(deadline: .now() + Self.perRowDuration) { [weak self] in
            guard let self = self, generation == self.generation else { return }
            self.unhighlightRow(at: index)
            let next = (index + 1) % Self.rowTexts.count
            self.runLoop(generation: generation, index: next)
        }
    }

    private func highlightRow(at index: Int) {
        guard rowContainers.indices.contains(index) else { return }
        tapIndicatorCenterY.constant = Self.rowCenterY(for: index)
        UIView.animate(withDuration: 0.3, animations: {
            self.layoutIfNeeded()
            self.tapIndicator.alpha = 1
            self.rowContainers[index].backgroundColor = UIColor.primary.withAlphaComponent(0.12)
        }, completion: { _ in
            UIView.animate(withDuration: 0.15, delay: 0, options: [.autoreverse], animations: {
                self.tapIndicator.transform = CGAffineTransform(scaleX: 0.72, y: 0.72)
            })
        })
    }

    private func unhighlightRow(at index: Int) {
        guard rowContainers.indices.contains(index) else { return }
        UIView.animate(withDuration: 0.25) {
            self.tapIndicator.alpha = 0
            self.tapIndicator.transform = .identity
            self.rowContainers[index].backgroundColor = .clear
        }
    }
}
