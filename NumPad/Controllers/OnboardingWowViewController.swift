//
//  OnboardingWowViewController.swift
//  NumPad
//
//  Step 1 of onboarding ("WELCOME", docs/plans/2026-07-16-onboarding-spectacle-plan.md §3 step 1):
//  a congratulatory montage, not a playable keyboard. It congratulates the purchase, then proves it
//  was smart by auto-rotating through four real contexts (cards, spreadsheets, quick math,
//  invoices), each one shown as digit-by-digit typing choreographed onto the accurate
//  `OnboardingKeyboardMockView` via `pressKey`/`setPack`. Math is one scenario among several here —
//  not the headline — per the owner's rev-2 note.
//

import UIKit

final class OnboardingWowViewController: UIViewController {
    var onContinue: (() -> Void)?

    private let mockView = OnboardingKeyboardMockView()
    private let scenarioCard = ScenarioCardView()
    private lazy var chipRow = ScenarioChipRow(scenarios: Self.scenarios)

    private static let scenarios: [Scenario] = Scenario.montage()
    private static let scenarioDuration: TimeInterval = 4.0
    private static let charInterval: TimeInterval = 0.07

    /// Bumped on every start/jump/stop so in-flight `asyncAfter` steps from a previous run
    /// recognize they're stale and quietly stop rescheduling — the same pattern the old mock view
    /// used, now living here since this controller owns the choreography.
    private var generation = 0
    private var currentIndex = 0

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .systemBackground
        buildLayout()
        chipRow.onSelect = { [weak self] index in self?.jumpToScenario(index) }

        // Started here (rather than viewWillAppear/viewDidAppear) because this step is added to the
        // onboarding container as a child view controller — later steps are swapped in after the
        // container is already on screen, and UIKit's automatic appearance-method forwarding only
        // covers children present at the container's OWN appearance transition. Starting from
        // viewDidLoad (called exactly once, right when this step first becomes the visible child)
        // sidesteps that entirely and keeps all onboarding steps consistent.
        startMontage()
    }

    /// Called by the container right before swapping away from this step, so the montage's
    /// recurring `asyncAfter` chain doesn't keep quietly ticking (and repainting) once off-screen.
    func stop() {
        stopMontage()
    }

    // MARK: - Layout

    private func buildLayout() {
        let headlineLabel = UILabel()
        headlineLabel.text = NSLocalizedString("Great choice.", comment: "Onboarding WELCOME step headline congratulating the purchase")
        headlineLabel.font = .preferredFont(for: .largeTitle, weight: .bold)
        headlineLabel.textAlignment = .center
        headlineLabel.numberOfLines = 0
        headlineLabel.adjustsFontForContentSizeCategory = true
        headlineLabel.translatesAutoresizingMaskIntoConstraints = false

        let subtitleLabel = UILabel()
        subtitleLabel.text = NSLocalizedString("You just gave every app a real number pad.", comment: "Onboarding WELCOME step subtitle")
        subtitleLabel.font = .preferredFont(forTextStyle: .body)
        subtitleLabel.textColor = .secondaryLabel
        subtitleLabel.textAlignment = .center
        subtitleLabel.numberOfLines = 0
        subtitleLabel.adjustsFontForContentSizeCategory = true
        subtitleLabel.translatesAutoresizingMaskIntoConstraints = false

        scenarioCard.translatesAutoresizingMaskIntoConstraints = false
        chipRow.translatesAutoresizingMaskIntoConstraints = false
        mockView.translatesAutoresizingMaskIntoConstraints = false

        let continueButton = UIButton(type: .system)
        continueButton.setTitle(NSLocalizedString("Get Started", comment: "Onboarding WELCOME step button to continue to the next step"), for: .normal)
        continueButton.titleLabel?.font = .preferredFont(for: .headline, weight: .bold)
        continueButton.backgroundColor = .primary
        continueButton.titleColor = .white
        continueButton.layer.cornerRadius = 14
        continueButton.translatesAutoresizingMaskIntoConstraints = false
        continueButton.accessibilityIdentifier = "onboarding.wow.continue"
        continueButton.addTarget(self, action: #selector(continueTapped), for: .touchUpInside)

        // Groups the scenario card + chip row into a single block that gets centered as a *unit* in
        // whatever room is left between the subtitle and the keyboard mock (`montageContainer`
        // below) — this is the fix for the "everything hugs the bottom, dead space under the
        // subtitle" defect: previously both edges of that block were only loosely bounded
        // (`>=`/`<=`, nothing pulling toward the middle), so the layout engine was free to (and did)
        // resolve all the slack as one gap above the block instead of splitting it.
        let montageStack = UIStackView(arrangedSubviews: [scenarioCard, chipRow])
        montageStack.axis = .vertical
        montageStack.spacing = 14
        montageStack.translatesAutoresizingMaskIntoConstraints = false

        let montageContainer = UIView()
        montageContainer.translatesAutoresizingMaskIntoConstraints = false
        montageContainer.addSubview(montageStack)

        view.addSubview(headlineLabel)
        view.addSubview(subtitleLabel)
        view.addSubview(montageContainer)
        view.addSubview(mockView)
        view.addSubview(continueButton)

        // Centering the stack's midpoint is intentionally NOT required priority: on a device/type-
        // size combination too short to fit the group at its natural size, this constraint yields
        // first (rather than the safety pins below breaking or an unrelated required constraint
        // getting silently dropped elsewhere), and the group just settles flush against the top of
        // its container instead of centering.
        let centerMontage = montageStack.centerYAnchor.constraint(equalTo: montageContainer.centerYAnchor)
        centerMontage.priority = .defaultHigh

        // Safety pins keeping the stack inside its container even when there isn't enough slack to
        // center it. One notch below required so that on a truly cramped screen THIS is what gives
        // (a few points of visual overlap at worst), never a required constraint elsewhere.
        let safetyPriority = UILayoutPriority(999)
        let stackFitsTop = montageStack.topAnchor.constraint(greaterThanOrEqualTo: montageContainer.topAnchor)
        stackFitsTop.priority = safetyPriority
        let stackFitsBottom = montageStack.bottomAnchor.constraint(lessThanOrEqualTo: montageContainer.bottomAnchor)
        stackFitsBottom.priority = safetyPriority

        NSLayoutConstraint.activate([
            // Headline/subtitle anchor near the top, clearing the container's dots row the same way
            // the other onboarding steps do.
            headlineLabel.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 88),
            headlineLabel.leadingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.leadingAnchor, constant: 32),
            headlineLabel.trailingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.trailingAnchor, constant: -32),

            subtitleLabel.topAnchor.constraint(equalTo: headlineLabel.bottomAnchor, constant: 8),
            subtitleLabel.leadingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.leadingAnchor, constant: 32),
            subtitleLabel.trailingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.trailingAnchor, constant: -32),

            // CTA pinned to the bottom...
            continueButton.leadingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.leadingAnchor, constant: 32),
            continueButton.trailingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.trailingAnchor, constant: -32),
            continueButton.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor, constant: -32),
            continueButton.heightAnchor.constraint(equalToConstant: 52),

            // ...keyboard snug above it (an exact gap, not a ceiling, so the mock's own natural size
            // — which flexes ±the pack row's height as scenarios rotate — never leaves a stray gap
            // to the CTA; that flex is absorbed upward, into `montageContainer`'s height, below).
            mockView.leadingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.leadingAnchor, constant: 24),
            mockView.trailingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.trailingAnchor, constant: -24),
            mockView.bottomAnchor.constraint(equalTo: continueButton.topAnchor, constant: -24),

            // The montage container's height IS the leftover space between the subtitle and the
            // keyboard (both edges pinned, not bounded) — everything inside it centers within that,
            // rather than the container inheriting size ambiguity from its content.
            montageContainer.topAnchor.constraint(equalTo: subtitleLabel.bottomAnchor, constant: 20),
            montageContainer.leadingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.leadingAnchor, constant: 28),
            montageContainer.trailingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.trailingAnchor, constant: -28),
            montageContainer.bottomAnchor.constraint(equalTo: mockView.topAnchor, constant: -20),

            montageStack.leadingAnchor.constraint(equalTo: montageContainer.leadingAnchor),
            montageStack.trailingAnchor.constraint(equalTo: montageContainer.trailingAnchor),
            stackFitsTop,
            stackFitsBottom,
            centerMontage
        ])
    }

    // MARK: - Montage choreography

    private func startMontage() {
        generation += 1
        let myGeneration = generation
        currentIndex = 0
        mockView.startAnimating()

        guard !Self.staticMontageRequired else {
            runStaticLoop(generation: myGeneration)
            return
        }
        runScenario(index: 0, generation: myGeneration)
    }

    /// Reduce Motion, or the `-calmOnboardingForUITest` launch argument — same quiescence
    /// rationale as the ENABLE walkthrough (see `DebugDeepLinkRoute.shouldCalmOnboardingForUITest`):
    /// the typed choreography reschedules forever, so under XCUITest the montage crossfades static
    /// scenario states instead.
    private static var staticMontageRequired: Bool {
        if UIAccessibility.isReduceMotionEnabled { return true }
        #if DEBUG
        return DebugDeepLinkRoute.shouldCalmOnboardingForUITest
        #else
        return false
        #endif
    }

    private func stopMontage() {
        generation += 1
        mockView.stopAnimating()
    }

    /// A chip tap jumps straight to that scenario and restarts the rotation timer from there,
    /// regardless of whether Reduce Motion is on.
    private func jumpToScenario(_ index: Int) {
        guard Self.scenarios.indices.contains(index) else { return }
        generation += 1
        let myGeneration = generation
        currentIndex = index

        guard !Self.staticMontageRequired else {
            showStatic(index: index, animated: false)
            scheduleStaticAdvance(generation: myGeneration)
            return
        }
        runScenario(index: index, generation: myGeneration)
    }

    // MARK: Normal-motion path — typed choreography

    private func runScenario(index: Int, generation: Int) {
        guard generation == self.generation else { return }
        let scenario = Self.scenarios[index]
        currentIndex = index
        chipRow.setActiveIndex(index)
        scenarioCard.configure(scenario: scenario)
        mockView.setPack(scenario.pack)

        typeSteps(scenario.steps, stepIndex: 0, accumulated: "", scenario: scenario, generation: generation)
    }

    private func typeSteps(_ steps: [ScenarioStep], stepIndex: Int, accumulated: String, scenario: Scenario, generation: Int) {
        guard generation == self.generation else { return }
        guard stepIndex < steps.count else {
            finishTyping(scenario: scenario, generation: generation)
            return
        }
        let step = steps[stepIndex]
        let newText = accumulated + step.insertedText
        scenarioCard.setTypedText(newText)
        if let keyLabel = step.keyLabel {
            mockView.pressKey(withLabel: keyLabel)
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + Self.charInterval) { [weak self] in
            self?.typeSteps(steps, stepIndex: stepIndex + 1, accumulated: newText, scenario: scenario, generation: generation)
        }
    }

    private func finishTyping(scenario: Scenario, generation: Int) {
        guard generation == self.generation else { return }
        if let result = scenario.resultText {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { [weak self] in
                guard let self = self, generation == self.generation else { return }
                self.scenarioCard.showResult(result)
            }
        }
        let typingDuration = Double(scenario.steps.count) * Self.charInterval
        let hold = max(0.6, Self.scenarioDuration - typingDuration)
        DispatchQueue.main.asyncAfter(deadline: .now() + hold) { [weak self] in
            guard let self = self, generation == self.generation else { return }
            let next = (self.currentIndex + 1) % Self.scenarios.count
            self.runScenario(index: next, generation: generation)
        }
    }

    // MARK: Reduce Motion path — static cards, crossfaded

    /// No typing choreography, no key-press flashing — just the scenario's fully-settled state,
    /// crossfaded to the next one on the same rotation timer. The keyboard mock still renders
    /// complete (including the pack row for scenarios that have one).
    private func runStaticLoop(generation: Int) {
        guard generation == self.generation else { return }
        showStatic(index: currentIndex, animated: false)
        scheduleStaticAdvance(generation: generation)
    }

    private func scheduleStaticAdvance(generation: Int) {
        DispatchQueue.main.asyncAfter(deadline: .now() + Self.scenarioDuration) { [weak self] in
            guard let self = self, generation == self.generation else { return }
            self.currentIndex = (self.currentIndex + 1) % Self.scenarios.count
            self.showStatic(index: self.currentIndex, animated: true)
            self.scheduleStaticAdvance(generation: generation)
        }
    }

    private func showStatic(index: Int, animated: Bool) {
        let scenario = Self.scenarios[index]
        chipRow.setActiveIndex(index)
        mockView.setPack(scenario.pack) // setPack is itself Reduce-Motion-aware (instant swap)

        guard animated else {
            scenarioCard.configureStatic(scenario: scenario)
            return
        }
        UIView.transition(with: scenarioCard, duration: 0.3, options: .transitionCrossDissolve) {
            self.scenarioCard.configureStatic(scenario: scenario)
        }
    }

    @objc private func continueTapped() {
        onContinue?()
    }
}

// MARK: - Scenario model (pure data + choreography steps)

/// One character of a scenario's typed content. `keyLabel` is the mock key to flash for it, or
/// `nil` for characters that are cosmetic field formatting rather than an actual keystroke (e.g.
/// the space auto-inserted between card-number groups).
private struct ScenarioStep {
    let insertedText: String
    let keyLabel: String?
}

private struct Scenario {
    let emoji: String
    let title: String
    /// Short label for the scenario chip row (distinct from `title` — "Cards" vs. "Card entry" —
    /// since the chip has to read at a glance next to an emoji in a fixed-width capsule).
    let chipTitle: String
    /// `nil` renders the default numpad (no pack row) — accurate for contexts that don't reach for
    /// a pack (cards, spreadsheets).
    let pack: KeyboardType?
    let steps: [ScenarioStep]
    /// Non-nil only for the math scenario's live result chip.
    let resultText: String?
    let accessibilityDescription: String

    var fullDisplayText: String { steps.map { $0.insertedText }.joined() }
    /// "💳 Cards" — the chip's full display text.
    var chipDisplayText: String { "\(emoji) \(chipTitle)" }
}

private extension Scenario {
    /// The 4-scenario auto-rotating loop: cards → sheets → quick math → invoices (plan §3 step 1).
    static func montage() -> [Scenario] {
        [
            Scenario(
                emoji: "💳",
                title: NSLocalizedString("Card entry", comment: "Onboarding WELCOME montage scenario 1 title"),
                chipTitle: NSLocalizedString("Cards", comment: "Onboarding WELCOME montage scenario 1 short chip label"),
                pack: nil,
                steps: typedSteps("4111 4111 4111 1111"),
                resultText: nil,
                accessibilityDescription: NSLocalizedString("Demo: typing a card number into a payment field with the default number pad.", comment: "Onboarding WELCOME montage scenario 1 accessibility description")
            ),
            Scenario(
                emoji: "📊",
                title: NSLocalizedString("Spreadsheets", comment: "Onboarding WELCOME montage scenario 2 title"),
                chipTitle: NSLocalizedString("Sheets", comment: "Onboarding WELCOME montage scenario 2 short chip label"),
                pack: nil,
                steps: typedSteps("1,284.50"),
                resultText: nil,
                accessibilityDescription: NSLocalizedString("Demo: typing a figure into a spreadsheet cell, using the comma and period keys.", comment: "Onboarding WELCOME montage scenario 2 accessibility description")
            ),
            Scenario(
                emoji: "🧮",
                title: NSLocalizedString("Quick math", comment: "Onboarding WELCOME montage scenario 3 title"),
                chipTitle: NSLocalizedString("Math", comment: "Onboarding WELCOME montage scenario 3 short chip label"),
                pack: .math,
                steps: typedSteps("25×4=", keyOverrides: ["×": "*"]),
                resultText: mathResultText(),
                accessibilityDescription: NSLocalizedString("Demo: solving 25 times 4 on the Math pack, with the answer appearing automatically.", comment: "Onboarding WELCOME montage scenario 3 accessibility description")
            ),
            Scenario(
                emoji: "🧾",
                title: NSLocalizedString("Invoices & codes", comment: "Onboarding WELCOME montage scenario 4 title"),
                chipTitle: NSLocalizedString("Invoices", comment: "Onboarding WELCOME montage scenario 4 short chip label"),
                pack: .finance,
                steps: typedSteps("$128.50"),
                resultText: nil,
                accessibilityDescription: NSLocalizedString("Demo: typing a total with a currency symbol from the Finance pack.", comment: "Onboarding WELCOME montage scenario 4 accessibility description")
            )
        ]
    }

    /// Splits `text` into per-character steps. `keyOverrides` maps a display character to a
    /// *different* real key label (used for "×", which the scenario card shows for readability
    /// while the actual Math pack key underneath is labeled "*" — see `Item.pack(type:)`'s `.math`
    /// case). A literal space types no key (cosmetic grouping only, e.g. card-number formatting).
    static func typedSteps(_ text: String, keyOverrides: [Character: String] = [:]) -> [ScenarioStep] {
        text.map { character in
            guard character != " " else { return ScenarioStep(insertedText: " ", keyLabel: nil) }
            let label = keyOverrides[character] ?? String(character)
            return ScenarioStep(insertedText: String(character), keyLabel: label)
        }
    }

    /// `Calculator.evaluate` already normalizes "×" to "*" internally, so this reads the exact
    /// value the shared calculator would compute for the same input — it can't silently drift from
    /// the real evaluator. Falls back to the known answer if evaluation somehow fails (fixed
    /// literal input, so in practice this branch never runs).
    static func mathResultText() -> String {
        let value = Calculator.evaluate("25×4").map { Calculator.format($0) } ?? "100"
        return String(format: NSLocalizedString("= %@", comment: "Onboarding WELCOME montage math scenario result chip; placeholder is the computed answer"), value)
    }
}

// MARK: - Scenario card

/// The context card above the keyboard mock: an emoji + title identifying the scene, a field that
/// fills with typed text, and (math only) a result chip — mirrors the field/chip visual language
/// the original WOW mock used for its live-math demo.
private final class ScenarioCardView: UIView {
    private let emojiLabel = UILabel()
    private let titleLabel = UILabel()
    private let fieldBackground = UIView()
    private let typedLabel = UILabel()
    private let resultChip = UILabel()

    override init(frame: CGRect) {
        super.init(frame: frame)
        buildLayout()
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    private func buildLayout() {
        emojiLabel.font = .systemFont(ofSize: 28)
        emojiLabel.translatesAutoresizingMaskIntoConstraints = false

        titleLabel.font = .preferredFont(for: .headline, weight: .semibold)
        titleLabel.textColor = .label
        titleLabel.adjustsFontForContentSizeCategory = true
        titleLabel.translatesAutoresizingMaskIntoConstraints = false

        let titleRow = UIStackView(arrangedSubviews: [emojiLabel, titleLabel])
        titleRow.axis = .horizontal
        titleRow.spacing = 8
        titleRow.alignment = .center
        titleRow.translatesAutoresizingMaskIntoConstraints = false

        fieldBackground.backgroundColor = .secondarySystemBackground
        fieldBackground.layer.cornerRadius = 12
        fieldBackground.translatesAutoresizingMaskIntoConstraints = false

        typedLabel.font = UIFont.monospacedDigitSystemFont(ofSize: 20, weight: .medium)
        typedLabel.textColor = .label
        typedLabel.translatesAutoresizingMaskIntoConstraints = false

        resultChip.font = .preferredFont(forTextStyle: .headline)
        resultChip.textColor = .white
        resultChip.backgroundColor = .primary
        resultChip.textAlignment = .center
        resultChip.layer.cornerRadius = 14
        resultChip.layer.masksToBounds = true
        resultChip.alpha = 0
        resultChip.translatesAutoresizingMaskIntoConstraints = false

        addSubview(titleRow)
        addSubview(fieldBackground)
        fieldBackground.addSubview(typedLabel)
        addSubview(resultChip)

        NSLayoutConstraint.activate([
            titleRow.topAnchor.constraint(equalTo: topAnchor),
            titleRow.leadingAnchor.constraint(equalTo: leadingAnchor),
            titleRow.trailingAnchor.constraint(lessThanOrEqualTo: trailingAnchor),

            fieldBackground.topAnchor.constraint(equalTo: titleRow.bottomAnchor, constant: 12),
            fieldBackground.leadingAnchor.constraint(equalTo: leadingAnchor),
            fieldBackground.trailingAnchor.constraint(equalTo: trailingAnchor),
            fieldBackground.heightAnchor.constraint(equalToConstant: 56),
            fieldBackground.bottomAnchor.constraint(equalTo: bottomAnchor),

            typedLabel.leadingAnchor.constraint(equalTo: fieldBackground.leadingAnchor, constant: 16),
            typedLabel.trailingAnchor.constraint(lessThanOrEqualTo: resultChip.leadingAnchor, constant: -8),
            typedLabel.centerYAnchor.constraint(equalTo: fieldBackground.centerYAnchor),

            resultChip.trailingAnchor.constraint(equalTo: fieldBackground.trailingAnchor, constant: -12),
            resultChip.centerYAnchor.constraint(equalTo: fieldBackground.centerYAnchor),
            resultChip.heightAnchor.constraint(equalToConstant: 32),
            resultChip.widthAnchor.constraint(greaterThanOrEqualToConstant: 70)
        ])
    }

    /// Begins a scenario in its empty state, ready for `setTypedText`/`showResult` to fill in.
    func configure(scenario: Scenario) {
        emojiLabel.text = scenario.emoji
        titleLabel.text = scenario.title
        typedLabel.text = ""
        resultChip.alpha = 0
        resultChip.transform = .identity
        announce(scenario)
    }

    /// Reduce Motion: the scenario's fully-settled end state, all at once.
    func configureStatic(scenario: Scenario) {
        emojiLabel.text = scenario.emoji
        titleLabel.text = scenario.title
        typedLabel.text = scenario.fullDisplayText
        if let result = scenario.resultText {
            resultChip.text = result
            resultChip.alpha = 1
        } else {
            resultChip.alpha = 0
        }
        announce(scenario)
    }

    func setTypedText(_ text: String) {
        typedLabel.text = text
    }

    func showResult(_ text: String) {
        resultChip.text = text
        resultChip.transform = CGAffineTransform(scaleX: 0.6, y: 0.6)
        UIView.animate(withDuration: 0.35, delay: 0, usingSpringWithDamping: 0.6, initialSpringVelocity: 0.4, options: []) {
            self.resultChip.alpha = 1
            self.resultChip.transform = .identity
        }
    }

    private func announce(_ scenario: Scenario) {
        isAccessibilityElement = true
        accessibilityLabel = scenario.accessibilityDescription
    }
}

// MARK: - Scenario chip row

/// The only interactive element in the montage besides the CTA — the keyboard mock itself never is.
/// Tapping a chip jumps straight to that scenario and restarts the rotation timer. Labeled capsule
/// chips rather than bare dots, so this doesn't read as a second, unexplained dots row sitting right
/// under the onboarding container's own step indicator.
private final class ScenarioChipRow: UIView {
    private var chips: [UIButton] = []
    var onSelect: ((Int) -> Void)?

    init(scenarios: [Scenario]) {
        super.init(frame: .zero)

        let chipStack = UIStackView()
        chipStack.axis = .horizontal
        chipStack.spacing = 6
        chipStack.alignment = .center
        chipStack.translatesAutoresizingMaskIntoConstraints = false

        for (index, scenario) in scenarios.enumerated() {
            let chip = ScenarioChipRow.makeChip(for: scenario, index: index)
            chip.addTarget(self, action: #selector(tapped(_:)), for: .touchUpInside)
            chips.append(chip)
            chipStack.addArrangedSubview(chip)
        }

        // Wrapped in a non-bouncing scroll view as a guard: at default sizes the four compact chips
        // fit a 320pt-wide screen and this just centers them (see the content-vs-frame width
        // constraint below); at larger Dynamic Type sizes it becomes an actual horizontal scroller
        // instead of wrapping or clipping.
        let scrollView = UIScrollView()
        scrollView.showsHorizontalScrollIndicator = false
        scrollView.showsVerticalScrollIndicator = false
        scrollView.bounces = false
        scrollView.alwaysBounceHorizontal = false
        scrollView.alwaysBounceVertical = false
        scrollView.translatesAutoresizingMaskIntoConstraints = false

        addSubview(scrollView)
        scrollView.addSubview(chipStack)

        NSLayoutConstraint.activate([
            scrollView.leadingAnchor.constraint(equalTo: leadingAnchor),
            scrollView.trailingAnchor.constraint(equalTo: trailingAnchor),
            scrollView.topAnchor.constraint(equalTo: topAnchor),
            scrollView.bottomAnchor.constraint(equalTo: bottomAnchor),
            // Self-sizes to the chips' natural height — no magic-number height constant to keep in
            // sync with the chips' own font/insets.
            heightAnchor.constraint(equalTo: chipStack.heightAnchor),

            chipStack.topAnchor.constraint(equalTo: scrollView.contentLayoutGuide.topAnchor),
            chipStack.bottomAnchor.constraint(equalTo: scrollView.contentLayoutGuide.bottomAnchor),
            chipStack.leadingAnchor.constraint(greaterThanOrEqualTo: scrollView.contentLayoutGuide.leadingAnchor),
            chipStack.trailingAnchor.constraint(lessThanOrEqualTo: scrollView.contentLayoutGuide.trailingAnchor),
            chipStack.centerXAnchor.constraint(equalTo: scrollView.contentLayoutGuide.centerXAnchor),
            // The content guide is never narrower than the visible frame, so shorter-than-frame
            // content centers instead of hugging the leading edge; wider content (large Dynamic Type)
            // simply grows the content guide past the frame and scrolls, per the leading/trailing
            // `>=`/`<=` above.
            scrollView.contentLayoutGuide.widthAnchor.constraint(greaterThanOrEqualTo: scrollView.frameLayoutGuide.widthAnchor)
        ])
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    private static func makeChip(for scenario: Scenario, index: Int) -> UIButton {
        let chip = UIButton(type: .system)
        chip.tag = index
        chip.setTitle(scenario.chipDisplayText, for: .normal)
        chip.titleLabel?.font = .preferredFont(for: .footnote, weight: .regular)
        chip.titleLabel?.adjustsFontForContentSizeCategory = true
        // Guards against Dynamic Type pushing a chip past its width cap below — shrinks the text
        // instead of clipping/truncating it.
        chip.titleLabel?.adjustsFontSizeToFitWidth = true
        chip.titleLabel?.minimumScaleFactor = 0.7
        chip.titleLabel?.lineBreakMode = .byClipping
        chip.contentEdgeInsets = UIEdgeInsets(top: 5, left: 10, bottom: 5, right: 10)
        chip.backgroundColor = .tertiarySystemFill
        chip.titleColor = .secondaryLabel
        chip.layer.cornerRadius = 14
        chip.layer.masksToBounds = true
        chip.translatesAutoresizingMaskIntoConstraints = false
        chip.widthAnchor.constraint(lessThanOrEqualToConstant: 110).isActive = true
        chip.accessibilityIdentifier = "onboarding.wow.chip.\(index)"
        chip.accessibilityLabel = String(format: NSLocalizedString("Scenario: %@", comment: "Onboarding WELCOME montage chip accessibility label; placeholder is the scenario's short title"), scenario.chipTitle)
        chip.accessibilityTraits = .button
        return chip
    }

    /// A chip tap jumps straight to that scenario — see
    /// `OnboardingWowViewController.jumpToScenario(_:)`, which also restarts the rotation timer.
    func setActiveIndex(_ index: Int) {
        let applyState = {
            for (i, chip) in self.chips.enumerated() {
                let active = i == index
                chip.backgroundColor = active ? .primary : .tertiarySystemFill
                chip.titleColor = active ? .white : .secondaryLabel
                chip.titleLabel?.font = .preferredFont(for: .footnote, weight: active ? .semibold : .regular)
                chip.accessibilityTraits = active ? [.button, .selected] : .button
            }
        }
        guard !UIAccessibility.isReduceMotionEnabled else {
            applyState()
            return
        }
        UIView.transition(with: self, duration: 0.25, options: [.transitionCrossDissolve, .allowUserInteraction], animations: applyState)
    }

    @objc private func tapped(_ sender: UIButton) {
        onSelect?(sender.tag)
    }
}
