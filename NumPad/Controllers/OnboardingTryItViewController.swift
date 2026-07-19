//
//  OnboardingTryItViewController.swift
//  NumPad
//
//  Step 5 of onboarding, "MISSIONS" (docs/plans/2026-07-16-onboarding-spectacle-plan.md §3 step 5):
//  a real text field plus a 3-item checklist so the user's first real keystrokes with NumPad
//  happen where we can coach and celebrate them, rather than in some other app. Completing all
//  three missions plays the FINISH moment (§3 step 6, a three-stage numpad build-up) in place
//  before finally calling `onDone`; skipping via the ghost "Done" button goes straight to
//  `onDone` with no celebration — celebrations are earned (plan §2).
//
//  Hands off to the existing new-buyer paywall trigger — see `OnboardingViewController` /
//  `ViewController.presentFirstRunUpsellIfNeeded`.
//

import UIKit

// MARK: - Mission engine (pure, unit-tested via OnboardingMissionsTests)

/// A single MISSIONS-step mission: a short instruction with one key token to visually emphasize
/// (e.g. "25×4=", "%", "0"), and a pure predicate over the text field's before/after text that
/// decides when the mission counts as complete. Deliberately UIKit-free (plain `String`s, no
/// `NSAttributedString`) so it's trivially comparable in tests — the emphasis is applied by
/// `MissionRowView` at render time.
struct OnboardingMission {
    let id: String
    let title: String
    /// The substring of `title` to render emphasized. Assumed to occur in `title`; render-time
    /// lookup degrades gracefully (no emphasis) if it somehow doesn't.
    let highlightToken: String
    /// Pure completion check: given the field's text immediately before (`old`) and after
    /// (`new`) a single edit, whether this mission just completed.
    let check: (_ old: String, _ new: String) -> Bool
}

/// Builds the 3 MISSIONS-step missions and the pure predicates that detect their completion.
/// See docs/plans/2026-07-16-onboarding-spectacle-plan.md §3 step 5.
enum OnboardingMissionEngine {
    /// Always exactly 3 — missions are personalized (which *variant* of 2 and 3 shows), never
    /// added to or removed from.
    static let missionCount = 3

    /// Mission ① is always the math mission. Mission ② is the tax/tip overlay, swapped to the
    /// unit-conversion overlay only when the user is actually entitled to a conversion pack
    /// (Units or Cooking owned/Pro/paywall off — the "=" overlay works for them, so the mission
    /// is completable; rev 3 replaced the old claimed-pack trigger, since claims are gone from
    /// onboarding). Mission ③ is the clipboard history overlay, swapped to snippets when Full
    /// Access can't be assumed — clipboard history requires Full Access and a mission that can
    /// never be completed isn't a mission.
    ///
    /// `fullAccessLikely` is a real parameter (and honored here) for testability, but
    /// `OnboardingTryItViewController` always calls this with `false`. Full Access is an
    /// extension-side-only signal (`UIInputViewController.hasFullAccess`); there is no app-side
    /// API to read it (confirmed via a repo-wide search — the only `hasFullAccess` reads live in
    /// `Keyboard/KeyboardViewController.swift` and its views), so the container can't assert
    /// `true` without risking a promise it can't keep. Defaulting to the snippets variant means
    /// mission ③ is always reachable regardless of the Full Access toggle.
    static func missions(conversionPackEntitled: Bool, fullAccessLikely: Bool) -> [OnboardingMission] {
        let mission1 = OnboardingMission(
            id: "math",
            title: NSLocalizedString("Type 25×4= — watch the answer appear", comment: "Onboarding MISSIONS step: mission 1 instruction"),
            highlightToken: "25×4=",
            check: expressionResultDetected
        )

        let mission2: OnboardingMission
        if conversionPackEntitled {
            mission2 = OnboardingMission(
                id: "convert",
                title: NSLocalizedString("Long-press = — convert units", comment: "Onboarding MISSIONS step: mission 2 instruction when the user is entitled to a conversion pack"),
                highlightToken: "=",
                check: multiCharacterInsertionDetected
            )
        } else {
            mission2 = OnboardingMission(
                id: "taxtip",
                title: NSLocalizedString("Long-press % — tax & tip, right here", comment: "Onboarding MISSIONS step: mission 2 instruction"),
                highlightToken: "%",
                check: multiCharacterInsertionDetected
            )
        }

        let mission3: OnboardingMission
        if fullAccessLikely {
            mission3 = OnboardingMission(
                id: "clipboard",
                title: NSLocalizedString("Long-press 0 — your clipboard history", comment: "Onboarding MISSIONS step: mission 3 instruction"),
                highlightToken: "0",
                check: multiCharacterInsertionDetected
            )
        } else {
            mission3 = OnboardingMission(
                id: "snippets",
                title: NSLocalizedString("Long-press . — your snippets", comment: "Onboarding MISSIONS step: mission 3 instruction when Full Access can't be assumed"),
                highlightToken: ".",
                check: multiCharacterInsertionDetected
            )
        }

        return [mission1, mission2, mission3]
    }

    /// Mission ①'s detection heuristic: the field shows expression-then-result evidence — either
    /// the literal expression (`×` or `*`) immediately followed by the start of a numeric result,
    /// or (a looser net for however the "=" got resolved) the text simply ends with the known
    /// answer, `=100`.
    static func expressionResultDetected(old: String, new: String) -> Bool {
        for expression in ["25×4=", "25*4="] {
            if let range = new.range(of: expression), range.upperBound < new.endIndex, new[range.upperBound].isNumber {
                return true
            }
        }
        return new.hasSuffix("=100")
    }

    /// Missions ②/③'s detection heuristic: a long-press overlay (tax/tip result, conversion
    /// result, clipboard entry, snippet text) inserts its whole result as ONE editing change,
    /// whereas a typed keystroke inserts exactly one character. So: did this single change grow
    /// the text by 2+ characters? Deliberately simple/coarse — it's a "the user found the
    /// overlay" signal, not a content check. (Multi-character IME input or dictation would also
    /// trip it; accepted as a rare, harmless false positive for a checklist tick, not a gate.)
    static func multiCharacterInsertionDetected(old: String, new: String) -> Bool {
        return new.count >= old.count + 2
    }

    /// Whether every mission has been completed. Missions are always presented 3 at a time
    /// (personalization swaps *which* variant of ② and ③ shows, never the count), so completion
    /// is just "3 distinct mission ids have fired."
    static func allComplete(_ done: Set<String>) -> Bool {
        return done.count >= missionCount
    }

    /// The index of the FIRST incomplete mission whose check fires for this editing change, or
    /// nil. At most one mission completes per change: missions ② and ③ share the coarse
    /// "grew by 2+ characters" predicate, so a single overlay insertion (or the "=" key resolving
    /// mission ①'s numeric result) would otherwise tick several checkmarks at once and collapse
    /// the checklist before the user discovered each feature.
    static func firstCompletableMissionIndex(missions: [OnboardingMission],
                                             completed: Set<String>,
                                             old: String, new: String) -> Int? {
        for (index, mission) in missions.enumerated() where !completed.contains(mission.id) {
            if mission.check(old, new) { return index }
        }
        return nil
    }
}

// MARK: - View controller

final class OnboardingTryItViewController: UIViewController {
    var onDone: (() -> Void)?

    private let missions: [OnboardingMission]
    private var completedMissionIDs: Set<String> = []
    private var missionRows: [MissionRowView] = []
    private var didTransitionToFinish = false
    private var startTime = Date()

    private let textField = UITextField()
    private let doneButton = UIButton(type: .system)
    private let finishView = OnboardingFinishBuildUpView()
    private var contentStack: UIStackView?
    /// Both layouts live in a scroll view so accessibility Dynamic Type can never push the field,
    /// hints, or CTA off-screen with no way to reach them (this was the only step not scroll-safe
    /// — the same gap the PACKS step fixed in the 2.0.1 audit).
    private var contentScrollView: UIScrollView?
    /// The FINISH layout centers its (usually short) content vertically via a computed top inset,
    /// PACKS-style; the missions layout stays top-pinned by design.
    private var centersScrollContent = false

    /// Tracks the text as of the last mission evaluation so the `.editingChanged` safety net (see
    /// `textFieldEditingChanged`) never re-evaluates a transition the delegate already saw.
    private var lastObservedText = ""

    init() {
        // See `OnboardingMissionEngine.missions` for why `fullAccessLikely` is always `false`.
        // Conversion-pack entitlement (Units/Cooking unlocked — via purchase, Pro, grandfathering,
        // or the paywall being off) is what makes the "=" conversion overlay actually reachable.
        let conversionEntitled = !Monetization.isLocked(pack: .units) || !Monetization.isLocked(pack: .cooking)
        self.missions = OnboardingMissionEngine.missions(conversionPackEntitled: conversionEntitled, fullAccessLikely: false)
        super.init(nibName: nil, bundle: nil)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .systemBackground
        startTime = Date()
        buildMissionsLayout()

        // The missions point at Math-pack keys (25×4=, %): make the free Math pack the active one
        // so the row the instructions reference is actually on the keyboard. This is a real fresh-
        // install bug, not just replay residue — RC's default_pack default is `.default` (NO pack
        // row), so without this a brand-new user cannot type × or = at all without first
        // discovering the pack switcher. Math is free for everyone (rev 3), so this never
        // surfaces locked content.
        if KeyboardType.selected != .math {
            KeyboardType.selected = .math
            SettingsSync.post()
        }

        // Raise the keyboard once this step has settled on screen. Scheduled directly (rather than
        // from viewWillAppear/viewDidAppear) for the same containment reason documented in
        // OnboardingWowViewController — this step is swapped in after the onboarding container is
        // already visible, so automatic appearance-method forwarding doesn't reach it.
        // Skipped under `-calmOnboardingForUITest`: on a hardware-keyboard simulator with a
        // third-party keyboard active, focusing the field wedges the input session and every
        // XCUITest query after it (see DebugDeepLinkRoute.shouldCalmOnboardingForUITest).
        #if DEBUG
        guard !DebugDeepLinkRoute.shouldCalmOnboardingForUITest else { return }
        #endif
        focusTextFieldWhenSettled()
    }

    /// Focuses the field with retries. A single 0.5s-delayed `becomeFirstResponder` raced the
    /// container's 0.4s+ spring step-transition — firing while the view wasn't in a window yet is
    /// a silent no-op, which is exactly the "keyboard never popped up" report from the 2.0.1
    /// device pass. Retrying until the view is attached (bounded, and abandoned once the user has
    /// moved on to the FINISH state) makes the raise reliable without any timing assumptions.
    private func focusTextFieldWhenSettled(attempt: Int = 0) {
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { [weak self] in
            guard let self = self, !self.didTransitionToFinish, !self.textField.isFirstResponder else { return }
            if self.view.window != nil {
                self.textField.becomeFirstResponder()
            }
            if !self.textField.isFirstResponder && attempt < 4 {
                self.focusTextFieldWhenSettled(attempt: attempt + 1)
            }
        }
    }

    // MARK: MISSIONS layout

    private func buildMissionsLayout() {
        let headlineLabel = UILabel()
        headlineLabel.text = NSLocalizedString("Three tiny missions.", comment: "Onboarding MISSIONS step headline")
        headlineLabel.font = .preferredFont(for: .title1, weight: .bold)
        headlineLabel.textAlignment = .center
        headlineLabel.numberOfLines = 0

        let missionsStack = UIStackView()
        missionsStack.axis = .vertical
        missionsStack.spacing = 18
        missionRows = missions.map { mission in
            let row = MissionRowView(mission: mission)
            missionsStack.addArrangedSubview(row)
            return row
        }

        textField.borderStyle = .roundedRect
        textField.font = .preferredFont(forTextStyle: .title2)
        textField.textAlignment = .center
        textField.placeholder = NSLocalizedString("25×4=", comment: "Onboarding MISSIONS step text field placeholder example expression")
        textField.accessibilityIdentifier = "onboarding.tryIt.textField"
        textField.delegate = self
        textField.addTarget(self, action: #selector(textFieldEditingChanged), for: .editingChanged)

        // The accessory action ONLY lowers the keyboard — it must never end the wizard. The 2.0.1
        // device pass showed users tap the accessory checkmark expecting dismissal and instead got
        // dumped out of onboarding entirely (it was wired to the same skip handler as the ghost
        // Done button). A hide-keyboard glyph makes the intent unmistakable.
        let toolbar = UIToolbar()
        toolbar.sizeToFit()
        let flex = UIBarButtonItem(barButtonSystemItem: .flexibleSpace, target: nil, action: nil)
        let hideKeyboardItem = UIBarButtonItem(image: UIImage(systemName: "keyboard.chevron.compact.down"),
                                               style: .plain, target: self, action: #selector(hideKeyboardTapped))
        hideKeyboardItem.accessibilityLabel = NSLocalizedString("Hide keyboard", comment: "Accessibility label for the onboarding missions keyboard-dismiss accessory button")
        toolbar.items = [flex, hideKeyboardItem]
        textField.inputAccessoryView = toolbar

        // Ghost style — this is a skip action, not the primary CTA (that's "Start typing" in the
        // FINISH state below).
        doneButton.setTitle(NSLocalizedString("Done", comment: "Onboarding MISSIONS step ghost button to finish onboarding without completing every mission"), for: .normal)
        doneButton.titleLabel?.font = .preferredFont(forTextStyle: .subheadline)
        doneButton.accessibilityIdentifier = "onboarding.tryIt.done"
        doneButton.addTarget(self, action: #selector(skipDoneTapped), for: .touchUpInside)

        // iOS offers no API to force WHICH keyboard rises — the user's active keyboard appears.
        // For anyone whose active keyboard isn't NumPad, the globe hint is the only bridge.
        let switchHintLabel = UILabel()
        switchHintLabel.text = NSLocalizedString("Seeing a different keyboard? Tap 🌐 to switch to NumPad.", comment: "Onboarding MISSIONS step hint shown under the practice field for users whose active keyboard is not NumPad")
        switchHintLabel.font = .preferredFont(forTextStyle: .footnote)
        switchHintLabel.textColor = .secondaryLabel
        switchHintLabel.textAlignment = .center
        switchHintLabel.numberOfLines = 0
        switchHintLabel.adjustsFontForContentSizeCategory = true

        let stack = UIStackView(arrangedSubviews: [headlineLabel, missionsStack, textField, switchHintLabel, doneButton])
        stack.axis = .vertical
        stack.spacing = 24
        stack.setCustomSpacing(32, after: headlineLabel)
        stack.setCustomSpacing(32, after: missionsStack)
        stack.setCustomSpacing(10, after: textField)
        stack.translatesAutoresizingMaskIntoConstraints = false
        installScrollingContent(stack, topInset: 72, centered: false)

        textField.heightAnchor.constraint(equalToConstant: 52).isActive = true
    }

    /// Hosts a layout's stack inside a fresh scroll view. The scroll view's bottom follows the
    /// keyboard (`keyboardLayoutGuide`), so raising the system keyboard shrinks the scrollable
    /// area instead of covering the practice field at large type sizes.
    private func installScrollingContent(_ stack: UIStackView, topInset: CGFloat, centered: Bool) {
        contentScrollView?.removeFromSuperview()
        centersScrollContent = centered

        let scroll = UIScrollView()
        scroll.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(scroll)
        scroll.addSubview(stack)
        contentScrollView = scroll
        contentStack = stack

        NSLayoutConstraint.activate([
            scroll.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor),
            scroll.leadingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.leadingAnchor),
            scroll.trailingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.trailingAnchor),
            scroll.bottomAnchor.constraint(equalTo: view.keyboardLayoutGuide.topAnchor),

            stack.topAnchor.constraint(equalTo: scroll.contentLayoutGuide.topAnchor, constant: topInset),
            stack.leadingAnchor.constraint(equalTo: scroll.contentLayoutGuide.leadingAnchor, constant: 32),
            stack.trailingAnchor.constraint(equalTo: scroll.contentLayoutGuide.trailingAnchor, constant: -32),
            stack.bottomAnchor.constraint(equalTo: scroll.contentLayoutGuide.bottomAnchor, constant: -24),
            stack.widthAnchor.constraint(equalTo: scroll.frameLayoutGuide.widthAnchor, constant: -64)
        ])
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        guard centersScrollContent, let scroll = contentScrollView else { return }
        // Center shorter-than-viewport content by splitting leftover space into a top inset;
        // taller content gets inset 0 and simply scrolls (same trick as the PACKS step).
        let excess = scroll.bounds.height - scroll.contentSize.height
        scroll.contentInset.top = max(0, excess / 2)
    }

    // MARK: Mission detection

    private func evaluateMissions(old: String, new: String) {
        guard let index = OnboardingMissionEngine.firstCompletableMissionIndex(
            missions: missions, completed: completedMissionIDs, old: old, new: new) else { return }
        completeMission(missions[index], at: index)
    }

    private func completeMission(_ mission: OnboardingMission, at index: Int) {
        completedMissionIDs.insert(mission.id)
        missionRows[index].setCompleted(true, animated: true)
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
        UIAccessibility.post(notification: .announcement,
                              argument: String(format: NSLocalizedString("Mission complete: %@", comment: "VoiceOver announcement when an onboarding mission is completed; placeholder is the mission's instruction text"), mission.title))
        Analytics.logEvent(name: "onboarding_mission_completed", attributes: ["index": index, "id": mission.id])

        guard OnboardingMissionEngine.allComplete(completedMissionIDs), !didTransitionToFinish else { return }
        didTransitionToFinish = true
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { [weak self] in
            self?.transitionToFinish()
        }
    }

    // MARK: FINISH transition

    private func transitionToFinish() {
        textField.resignFirstResponder()
        // Exactly one element carries "onboarding.tryIt.done" at a time — the ghost Done button
        // is about to leave the hierarchy for good, so its identifier goes with it, and the new
        // "Start typing" CTA built below picks it up.
        doneButton.accessibilityIdentifier = nil
        contentStack?.removeFromSuperview()
        contentStack = nil
        contentScrollView?.removeFromSuperview()
        contentScrollView = nil

        buildFinishLayout()
    }

    private func buildFinishLayout() {
        let secondsElapsed = max(0, Int(Date().timeIntervalSince(startTime).rounded()))

        let headlineLabel = UILabel()
        headlineLabel.text = NSLocalizedString("You're a natural.", comment: "Onboarding FINISH step headline")
        headlineLabel.font = .preferredFont(for: .largeTitle, weight: .bold)
        headlineLabel.textAlignment = .center
        headlineLabel.numberOfLines = 0

        finishView.translatesAutoresizingMaskIntoConstraints = false

        let statsLabel = UILabel()
        statsLabel.text = String(format: NSLocalizedString("Set up in %d seconds · %d/%d missions", comment: "Onboarding FINISH step stats line; placeholders are elapsed seconds, completed missions, and total missions"),
                                  secondsElapsed, completedMissionIDs.count, OnboardingMissionEngine.missionCount)
        statsLabel.font = .preferredFont(forTextStyle: .subheadline)
        statsLabel.textColor = .secondaryLabel
        statsLabel.textAlignment = .center
        statsLabel.numberOfLines = 0

        let ctaButton = UIButton(type: .system)
        ctaButton.setTitle(NSLocalizedString("Start typing", comment: "Onboarding FINISH step primary CTA button"), for: .normal)
        ctaButton.titleLabel?.font = .preferredFont(for: .headline, weight: .bold)
        ctaButton.backgroundColor = .primary
        ctaButton.titleColor = .white
        ctaButton.layer.cornerRadius = 14
        ctaButton.accessibilityIdentifier = "onboarding.tryIt.done"
        ctaButton.addTarget(self, action: #selector(startTypingTapped), for: .touchUpInside)

        let stack = UIStackView(arrangedSubviews: [headlineLabel, finishView, statsLabel, ctaButton])
        stack.axis = .vertical
        stack.spacing = 20
        stack.setCustomSpacing(28, after: headlineLabel)
        stack.setCustomSpacing(28, after: finishView)
        stack.setCustomSpacing(12, after: statsLabel)
        stack.translatesAutoresizingMaskIntoConstraints = false
        // Scroll view + centering inset instead of a required top≥/bottom≤/centerY trio — at
        // accessibility type sizes that trio is unsatisfiable (content taller than the safe area)
        // and UIKit breaks an arbitrary constraint, which could clip the CTA off-screen.
        installScrollingContent(stack, topInset: 24, centered: true)

        ctaButton.heightAnchor.constraint(equalToConstant: 52).isActive = true

        finishView.play {}
    }

    // MARK: Actions

    @objc private func hideKeyboardTapped() {
        textField.resignFirstResponder()
    }

    @objc private func skipDoneTapped() {
        textField.resignFirstResponder()
        onDone?()
    }

    @objc private func startTypingTapped() {
        onDone?()
    }

    @objc private func textFieldEditingChanged() {
        // `.editingChanged` safety net: covers any text mutation that doesn't route through
        // `shouldChangeCharactersIn` below (rare, but cheap to guard against). Comparing against
        // `lastObservedText` rather than unconditionally re-evaluating avoids double-counting the
        // common case where the delegate already saw this exact change.
        let new = textField.text ?? ""
        guard new != lastObservedText else { return }
        evaluateMissions(old: lastObservedText, new: new)
        lastObservedText = new
    }
}

extension OnboardingTryItViewController: UITextFieldDelegate {
    /// The primary mission detector: this delegate method hands us the exact (old, new) pair for
    /// a single editing change — precisely what the mission predicates are defined over (see
    /// `OnboardingMissionEngine.multiCharacterInsertionDetected`'s "one change event" heuristic).
    /// A long-press overlay's whole-string insertion and a single keystroke both arrive here as
    /// one call each, with `string` holding exactly what was inserted.
    func textField(_ textField: UITextField, shouldChangeCharactersIn range: NSRange, replacementString string: String) -> Bool {
        let old = textField.text ?? ""
        let new: String
        if let swiftRange = Range(range, in: old) {
            new = old.replacingCharacters(in: swiftRange, with: string)
        } else {
            new = old + string
        }
        evaluateMissions(old: old, new: new)
        lastObservedText = new
        return true
    }
}

// MARK: - Mission checklist row

/// One row in the MISSIONS checklist: a ring that fills into a green(-tinted) checkmark (spring +
/// a light haptic — see `OnboardingTryItViewController.completeMission`) once its mission
/// completes, plus the mission's instruction with its key token emphasized. Reduce Motion applies
/// the completed state instantly, no spring.
private final class MissionRowView: UIView {
    private static let ringDiameter: CGFloat = 28

    private let ringView = UIView()
    private let checkmarkView = UIImageView(image: UIImage(systemName: "checkmark"))
    private let titleLabel = UILabel()
    private(set) var isCompleted = false

    init(mission: OnboardingMission) {
        super.init(frame: .zero)
        translatesAutoresizingMaskIntoConstraints = false

        ringView.layer.borderWidth = 2
        ringView.layer.borderColor = UIColor.separator.cgColor
        ringView.backgroundColor = .clear
        ringView.translatesAutoresizingMaskIntoConstraints = false

        checkmarkView.tintColor = .white
        checkmarkView.contentMode = .scaleAspectFit
        checkmarkView.alpha = 0
        checkmarkView.transform = CGAffineTransform(scaleX: 0.4, y: 0.4)
        checkmarkView.translatesAutoresizingMaskIntoConstraints = false

        titleLabel.attributedText = MissionRowView.attributedTitle(for: mission)
        titleLabel.numberOfLines = 0
        titleLabel.adjustsFontForContentSizeCategory = true

        addSubview(ringView)
        ringView.addSubview(checkmarkView)
        addSubview(titleLabel)
        titleLabel.translatesAutoresizingMaskIntoConstraints = false

        NSLayoutConstraint.activate([
            ringView.leadingAnchor.constraint(equalTo: leadingAnchor),
            ringView.topAnchor.constraint(greaterThanOrEqualTo: topAnchor),
            ringView.centerYAnchor.constraint(equalTo: centerYAnchor),
            ringView.widthAnchor.constraint(equalToConstant: Self.ringDiameter),
            ringView.heightAnchor.constraint(equalToConstant: Self.ringDiameter),

            checkmarkView.centerXAnchor.constraint(equalTo: ringView.centerXAnchor),
            checkmarkView.centerYAnchor.constraint(equalTo: ringView.centerYAnchor),
            checkmarkView.widthAnchor.constraint(equalToConstant: 14),
            checkmarkView.heightAnchor.constraint(equalToConstant: 14),

            titleLabel.leadingAnchor.constraint(equalTo: ringView.trailingAnchor, constant: 14),
            titleLabel.trailingAnchor.constraint(equalTo: trailingAnchor),
            titleLabel.topAnchor.constraint(equalTo: topAnchor),
            titleLabel.bottomAnchor.constraint(equalTo: bottomAnchor)
        ])

        isAccessibilityElement = true
        accessibilityTraits = .staticText
        accessibilityLabel = mission.title
        accessibilityValue = MissionRowView.accessibilityValue(completed: false)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        ringView.layer.cornerRadius = ringView.bounds.width / 2
    }

    func setCompleted(_ completed: Bool, animated: Bool) {
        guard completed != isCompleted else { return }
        isCompleted = completed
        accessibilityValue = MissionRowView.accessibilityValue(completed: completed)

        let apply = {
            self.ringView.backgroundColor = completed ? .primary : .clear
            self.ringView.layer.borderColor = (completed ? UIColor.primary : .separator).cgColor
            self.checkmarkView.alpha = completed ? 1 : 0
            self.checkmarkView.transform = .identity
        }

        guard animated, !UIAccessibility.isReduceMotionEnabled else {
            apply()
            return
        }
        checkmarkView.transform = CGAffineTransform(scaleX: 0.4, y: 0.4)
        UIView.animate(withDuration: 0.45, delay: 0, usingSpringWithDamping: 0.55, initialSpringVelocity: 0.6, options: [], animations: apply)
    }

    private static func accessibilityValue(completed: Bool) -> String {
        completed
            ? NSLocalizedString("Completed", comment: "Accessibility value for an onboarding mission row once completed")
            : NSLocalizedString("Not completed", comment: "Accessibility value for an onboarding mission row before it's completed")
    }

    private static func attributedTitle(for mission: OnboardingMission) -> NSAttributedString {
        let bodyFont = UIFont.preferredFont(forTextStyle: .body)
        let result = NSMutableAttributedString(string: mission.title, attributes: [.font: bodyFont])
        if let range = mission.title.range(of: mission.highlightToken) {
            let nsRange = NSRange(range, in: mission.title)
            result.addAttributes([
                .font: UIFont.preferredFont(for: .body, weight: .bold),
                .foregroundColor: UIColor.primary
            ], range: nsRange)
        }
        return result
    }
}

// MARK: - FINISH: three-stage numpad build-up

/// The FINISH step's three-stage numpad build-up (owner spec,
/// docs/plans/2026-07-16-onboarding-spectacle-plan.md §3 step 6, rev 3):
///  1. **Start** — the mini numpad: a 3×3 digit grid + "0" below.
///  2. **Grow** — the remaining non-pack keys (the slot column, and the bottom row's pack-switch/
///     globe/backspace/return) animate in all at once, spring-driven; "0" glides from its mini
///     spot into its real bottom-row slot simply because its siblings appear around it in the
///     same `UIStackView` row.
///  3. **Crown** — the **Math pack row** cascades in above the grid, left-to-right, ~40ms/key.
///     Math is everyone's free pack (rev 3), so the crown stage ALWAYS plays — the rev-2
///     claimed-pack variant left skippers with no third act. Labels come from
///     `OnboardingMockLayout.build(pack: .math)` (the unit-tested single source that hand-mirrors
///     the Keyboard target's math row — `PackKeys.symbols(for: .math)` is `[]`).
/// Reduce Motion collapses straight to the finished state — one static frame, no movement.
fileprivate final class OnboardingFinishBuildUpView: UIView {
    private static let stage2Delay: TimeInterval = 0.6
    private static let stage3Delay: TimeInterval = 0.25
    private static let stage3PerKeyDelay: TimeInterval = 0.04

    private let rowsStack = UIStackView()
    private var packRow: UIStackView?
    private var slotKeys: [MiniKeyView] = []
    private var bottomExtraKeys: [MiniKeyView] = []

    override init(frame: CGRect) {
        super.init(frame: frame)
        buildStage1Layout()
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    private func buildStage1Layout() {
        alpha = 0
        rowsStack.axis = .vertical
        rowsStack.spacing = 6
        rowsStack.alignment = .center
        rowsStack.isUserInteractionEnabled = false
        rowsStack.translatesAutoresizingMaskIntoConstraints = false
        addSubview(rowsStack)
        NSLayoutConstraint.activate([
            rowsStack.leadingAnchor.constraint(greaterThanOrEqualTo: leadingAnchor),
            rowsStack.trailingAnchor.constraint(lessThanOrEqualTo: trailingAnchor),
            rowsStack.topAnchor.constraint(equalTo: topAnchor),
            rowsStack.bottomAnchor.constraint(equalTo: bottomAnchor),
            rowsStack.centerXAnchor.constraint(equalTo: centerXAnchor)
        ])

        // Rows 1–3: digits 1–9, each row's trailing slot key (comma/period/space, real labels via
        // CustomKeys) hidden until stage 2.
        let slotTokens = CustomKeys.slots
        for r in 0..<3 {
            let digitKeys = [String(r * 3 + 1), String(r * 3 + 2), String(r * 3 + 3)].map { MiniKeyView(text: $0) }
            let slotKey = MiniKeyView(text: CustomKeys.displayName(for: slotTokens[r]))
            slotKey.isHidden = true
            slotKeys.append(slotKey)

            let row = UIStackView(arrangedSubviews: digitKeys + [slotKey])
            row.axis = .horizontal
            row.spacing = 6
            row.alignment = .center
            rowsStack.addArrangedSubview(row)
        }

        // Bottom row: pack-switch/globe/back/return hidden until stage 2 — with only "0" visible,
        // this row (centered under the grid via `rowsStack`'s alignment) IS the mini numpad's
        // standalone "0 below the 3×3 grid."
        let packSwitchKey = MiniKeyView(systemImageName: KeyGlyph.packSwitch)
        let zeroKey = MiniKeyView(text: "0")
        let backKey = MiniKeyView(systemImageName: "delete.left")
        let returnKey = MiniKeyView(systemImageName: "return")
        bottomExtraKeys = [packSwitchKey, backKey, returnKey]
        bottomExtraKeys.forEach { $0.isHidden = true }

        let bottomRow = UIStackView(arrangedSubviews: [packSwitchKey, zeroKey, backKey, returnKey])
        bottomRow.axis = .horizontal
        bottomRow.spacing = 6
        bottomRow.alignment = .center
        rowsStack.addArrangedSubview(bottomRow)

        // The individual mini keys are decorative and never interactive — VoiceOver gets one
        // description for the whole animation instead (set in `play`).
        isAccessibilityElement = true
        accessibilityElementsHidden = true
        accessibilityTraits = .staticText
    }

    /// The crown row's key labels — the Math pack row, single-sourced from the same unit-tested
    /// builder every onboarding keyboard mock renders from.
    private static var crownLabels: [String] {
        (OnboardingMockLayout.build(pack: .math).packRow ?? []).map { $0.label }
    }

    /// Plays the build-up once. `completion` fires after the last stage settles.
    func play(completion: @escaping () -> Void) {
        accessibilityLabel = OnboardingFinishBuildUpView.accessibilityDescription

        guard !UIAccessibility.isReduceMotionEnabled else {
            applyFinalStateInstantly()
            completion()
            return
        }

        alpha = 0
        transform = CGAffineTransform(scaleX: 0.92, y: 0.92)
        UIView.animate(withDuration: 0.3, animations: {
            self.alpha = 1
            self.transform = .identity
        })

        DispatchQueue.main.asyncAfter(deadline: .now() + Self.stage2Delay) { [weak self] in
            self?.playStage2 {
                self?.playStage3(completion: completion)
            }
        }
    }

    private func playStage2(completion: @escaping () -> Void) {
        UIView.animate(withDuration: 0.55, delay: 0, usingSpringWithDamping: 0.72, initialSpringVelocity: 0.4, options: [], animations: {
            self.slotKeys.forEach { $0.isHidden = false }
            self.bottomExtraKeys.forEach { $0.isHidden = false }
            self.layoutIfNeeded()
        }, completion: { _ in
            DispatchQueue.main.asyncAfter(deadline: .now() + Self.stage3Delay) {
                completion()
            }
        })
    }

    private func playStage3(completion: @escaping () -> Void) {
        let labels = Self.crownLabels
        guard !labels.isEmpty else {
            completion()
            return
        }

        let row = buildPackRow(labels: labels)
        row.arrangedSubviews.forEach { key in
            key.alpha = 0
            key.transform = CGAffineTransform(translationX: 0, y: 10)
        }
        packRow = row

        // Animate the row's OWN insertion (the space it claims above the grid) with a quick
        // spring, same "toggle inside an animation block" trick stage 2 uses for isHidden — so
        // everything below it (stats, CTA) eases down instead of jumping, concurrently with the
        // per-key stagger below.
        UIView.animate(withDuration: 0.3, delay: 0, usingSpringWithDamping: 0.8, initialSpringVelocity: 0.3, options: [], animations: {
            self.rowsStack.insertArrangedSubview(row, at: 0)
            self.layoutIfNeeded()
        })

        var lastDelay: TimeInterval = 0
        for (index, key) in row.arrangedSubviews.enumerated() {
            let delay = TimeInterval(index) * Self.stage3PerKeyDelay
            lastDelay = delay
            UIView.animate(withDuration: 0.25, delay: delay, options: [.curveEaseOut], animations: {
                key.alpha = 1
                key.transform = .identity
            })
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + lastDelay + 0.3) {
            completion()
        }
    }

    private func applyFinalStateInstantly() {
        alpha = 1
        transform = .identity
        slotKeys.forEach { $0.isHidden = false }
        bottomExtraKeys.forEach { $0.isHidden = false }
        packRow?.removeFromSuperview()
        packRow = nil

        let labels = Self.crownLabels
        guard !labels.isEmpty else { return }
        let row = buildPackRow(labels: labels)
        packRow = row
        rowsStack.insertArrangedSubview(row, at: 0)
    }

    /// Tile width is computed from the view's own current width (falling back to the screen width
    /// on the very first call, before any layout pass) rather than a hardcoded guess, and divides
    /// by the actual label count — pack rows are 10–11 keys (`PackKeys.symbols`/`.programmer`
    /// return 11) — so the row always fits without overflowing onto narrower phones.
    private func buildPackRow(labels: [String]) -> UIStackView {
        let spacing: CGFloat = 4
        let availableWidth = max(bounds.width, UIScreen.main.bounds.width - 64)
        let tileWidth = max(18, min(30, (availableWidth - CGFloat(labels.count - 1) * spacing) / CGFloat(labels.count)))

        let row = UIStackView(arrangedSubviews: labels.map { MiniKeyView(text: $0, width: tileWidth, height: 34, accent: true) })
        row.axis = .horizontal
        row.spacing = spacing
        row.alignment = .center
        return row
    }

    private static var accessibilityDescription: String {
        NSLocalizedString("An animation of your NumPad keyboard assembling itself, from a simple number pad into its full layout topped with the free Math pack row.", comment: "Accessibility description for the onboarding finish keyboard build-up animation")
    }
}

/// A small, non-interactive keyboard-key tile — the atom of `OnboardingFinishBuildUpView`. Shows
/// either a short text label (digits, slot key names) or an SF Symbol (pack-switch/globe/
/// backspace/return), matching the icon language `KeyGlyph`/`Cell` already use on the real
/// keyboard. `accent` tints it to read as "your pack" during the FINISH stage 3 cascade.
private final class MiniKeyView: UIView {
    init(text: String? = nil, systemImageName: String? = nil, width: CGFloat = 40, height: CGFloat = 40, accent: Bool = false) {
        super.init(frame: .zero)
        translatesAutoresizingMaskIntoConstraints = false
        backgroundColor = accent ? UIColor.primary.withAlphaComponent(0.15) : .secondarySystemBackground
        layer.cornerRadius = 8
        layer.borderWidth = 1
        layer.borderColor = (accent ? UIColor.primary : .separator).cgColor
        isAccessibilityElement = false

        widthAnchor.constraint(equalToConstant: width).isActive = true
        heightAnchor.constraint(equalToConstant: height).isActive = true

        if let text = text {
            let label = UILabel()
            label.text = text
            label.font = .systemFont(ofSize: min(15, width * 0.42), weight: .medium)
            label.textColor = accent ? .primary : .label
            label.textAlignment = .center
            label.adjustsFontSizeToFitWidth = true
            label.minimumScaleFactor = 0.5
            label.translatesAutoresizingMaskIntoConstraints = false
            addSubview(label)
            NSLayoutConstraint.activate([
                label.centerXAnchor.constraint(equalTo: centerXAnchor),
                label.centerYAnchor.constraint(equalTo: centerYAnchor),
                label.leadingAnchor.constraint(greaterThanOrEqualTo: leadingAnchor, constant: 2),
                label.trailingAnchor.constraint(lessThanOrEqualTo: trailingAnchor, constant: -2)
            ])
        } else if let systemImageName = systemImageName {
            let imageView = UIImageView(image: UIImage(systemName: systemImageName))
            imageView.tintColor = accent ? .primary : .label
            imageView.contentMode = .scaleAspectFit
            imageView.translatesAutoresizingMaskIntoConstraints = false
            addSubview(imageView)
            NSLayoutConstraint.activate([
                imageView.centerXAnchor.constraint(equalTo: centerXAnchor),
                imageView.centerYAnchor.constraint(equalTo: centerYAnchor),
                imageView.widthAnchor.constraint(equalToConstant: width * 0.45),
                imageView.heightAnchor.constraint(equalToConstant: height * 0.45)
            ])
        }
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
}
