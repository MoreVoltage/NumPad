//
//  OnboardingViewController.swift
//  NumPad
//
//  Container for the 5-step interactive first-run onboarding (WOW -> PACKS -> LOOK -> ENABLE ->
//  TRY IT), presented
//  full-screen, once, ahead of the app's normal launch flow (see ViewController.finishLaunch /
//  OnboardingFlow.shouldShow). Skippable at every step; either finishing naturally or skipping calls
//  `completion` after dismissal so the caller can hand off to the existing first-run-upsell funnel
//  (`ViewController.presentFirstRunUpsellIfNeeded`) exactly once, at the moment onboarding ends.
//

import UIKit

final class OnboardingViewController: UIViewController {
    private let completion: () -> Void
    /// Set (before presentation) by the DEBUG replay route so the ENABLE step shows itself even
    /// when the keyboard is already enabled — see
    /// `OnboardingEnableViewController.suppressAutoAdvanceForReplay`. Never set on the organic
    /// first-run flow.
    var isDebugReplay = false
    private var currentStep: OnboardingStep = .wow
    /// Anchor for the `onboarding_completed` duration metric (time-to-value, plan §6).
    private let presentedAt = Date()
    private var currentChild: UIViewController?

    private let progressView = OnboardingProgressView(stepCount: OnboardingStep.allCases.count)
    private let skipButton = UIButton(type: .system)

    private lazy var wowViewController: OnboardingWowViewController = {
        let vc = OnboardingWowViewController()
        vc.onContinue = { [weak self] in self?.advance(from: .wow) }
        return vc
    }()
    private lazy var packsViewController: OnboardingPacksViewController = {
        let vc = OnboardingPacksViewController()
        vc.onContinue = { [weak self] in self?.advance(from: .packs) }
        return vc
    }()
    private lazy var lookViewController: OnboardingLookViewController = {
        let vc = OnboardingLookViewController()
        vc.onContinue = { [weak self] in self?.advance(from: .look) }
        return vc
    }()
    private lazy var enableViewController: OnboardingEnableViewController = {
        let vc = OnboardingEnableViewController()
        vc.suppressAutoAdvanceForReplay = isDebugReplay
        vc.onEnabled = { [weak self] in self?.advance(from: .enable) }
        // Deferring ("I'll do this later") advances the flow without faking enablement — the Home
        // Instructions row remains the standing recovery path (plan §5).
        vc.onDeferred = { [weak self] in self?.advance(from: .enable) }
        return vc
    }()
    private lazy var tryItViewController: OnboardingTryItViewController = {
        let vc = OnboardingTryItViewController()
        vc.onDone = { [weak self] in self?.complete() }
        return vc
    }()

    init(completion: @escaping () -> Void) {
        self.completion = completion
        super.init(nibName: nil, bundle: nil)
        modalPresentationStyle = .fullScreen
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .systemBackground

        skipButton.setTitle(NSLocalizedString("Skip", comment: "Onboarding: dismiss the first-run walkthrough"), for: .normal)
        skipButton.titleLabel?.font = .preferredFont(forTextStyle: .subheadline)
        skipButton.accessibilityIdentifier = "onboarding.skip"
        skipButton.addTarget(self, action: #selector(skipTapped), for: .touchUpInside)
        skipButton.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(skipButton)

        progressView.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(progressView)

        NSLayoutConstraint.activate([
            skipButton.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 8),
            skipButton.trailingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.trailingAnchor, constant: -16),

            progressView.centerYAnchor.constraint(equalTo: skipButton.centerYAnchor),
            progressView.centerXAnchor.constraint(equalTo: view.centerXAnchor)
        ])

        showStep(.wow, animated: false)
    }

    private func child(for step: OnboardingStep) -> UIViewController {
        switch step {
        case .wow: return wowViewController
        case .packs: return packsViewController
        case .look: return lookViewController
        case .enable: return enableViewController
        case .tryIt: return tryItViewController
        }
    }

    private func advance(from step: OnboardingStep) {
        // Plain declaration-order advance — rev 3 has no conditionally-present step (the PACKS
        // showcase shows for everyone, unlike the FREE PACK claim it replaced). Gated on
        // `isFinishing`: ENABLE's celebration fires `onEnabled` ~1s late, and if the user tapped
        // Skip in that window the wizard is mid-dismissal — advancing then would force-switch the
        // pack (TRY IT's viewDidLoad) and log a phantom step view for a user who left.
        guard !isFinishing, currentStep == step, let next = step.next else { return }
        if step == .wow { wowViewController.stop() }
        if step == .enable { enableViewController.stop() }
        showStep(next, animated: true)
    }

    private func showStep(_ step: OnboardingStep, animated: Bool) {
        currentStep = step
        progressView.currentIndex = step.rawValue
        transition(to: child(for: step), animated: animated)
        Analytics.logEvent(name: "onboarding_step_viewed", attributes: ["step": step.analyticsValue])
    }

    private func transition(to child: UIViewController, animated: Bool) {
        guard child !== currentChild else { return }
        let previous = currentChild

        addChild(child)
        child.view.translatesAutoresizingMaskIntoConstraints = false
        view.insertSubview(child.view, at: 0)
        // Steps render as a centered column capped at 600pt: full-bleed on every iPhone (which is
        // narrower), a phone-like column on iPad instead of edge-to-edge stretched content (2.0.1
        // device-pass note: iPad is a different experience). Both the container and every step use
        // .systemBackground, so the letterboxing is invisible.
        let fullWidth = child.view.widthAnchor.constraint(equalTo: view.widthAnchor)
        fullWidth.priority = UILayoutPriority(999)
        NSLayoutConstraint.activate([
            child.view.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            child.view.widthAnchor.constraint(lessThanOrEqualToConstant: 600),
            fullWidth,
            child.view.topAnchor.constraint(equalTo: view.topAnchor),
            child.view.bottomAnchor.constraint(equalTo: view.bottomAnchor)
        ])
        child.didMove(toParent: self)
        currentChild = child

        let removePrevious: () -> Void = {
            previous?.willMove(toParent: nil)
            previous?.view.removeFromSuperview()
            previous?.removeFromParent()
        }

        guard animated, let previous = previous, !UIAccessibility.isReduceMotionEnabled else {
            removePrevious()
            return
        }

        child.view.alpha = 0
        child.view.transform = CGAffineTransform(translationX: 24, y: 0)
        UIView.animate(withDuration: 0.4, delay: 0, usingSpringWithDamping: 0.9, initialSpringVelocity: 0, options: [.curveEaseInOut], animations: {
            child.view.alpha = 1
            child.view.transform = .identity
            previous.view.alpha = 0
        }, completion: { _ in
            removePrevious()
        })
    }

    @objc private func skipTapped() {
        // Log AFTER the finish guard passes — a double-tap on Skip (or Skip after Done) must not
        // double-count the event; `finish()` runs at most once, so the log must share its gate.
        guard !isFinishing else { return }
        Analytics.logEvent(name: "onboarding_skipped", attributes: ["step": currentStep.analyticsValue])
        finish()
    }

    private func complete() {
        guard !isFinishing else { return } // same double-tap dedupe as skipTapped
        var attributes: [String: Any] = ["duration_s": Int(Date().timeIntervalSince(presentedAt))]
        if let pack = Monetization.claimedFreePack {
            attributes["claimed_pack"] = pack.rawValue
        }
        Analytics.logEvent(name: "onboarding_completed", attributes: attributes)
        finish()
    }

    private var isFinishing = false

    private func finish() {
        guard !isFinishing else { return }
        isFinishing = true
        // Dismiss via the PRESENTER, not self: on the missions step iOS can present its own sheet
        // over the keyboard (the "Quickly Change Keyboards" tutorial) from this presentation
        // context, and `self.dismiss` would then dismiss THAT sheet instead of the wizard — the
        // Done tap appears to do nothing (2.0.1 device pass). The presenter's dismiss always
        // tears down the whole presented stack, wizard included.
        let dismisser = presentingViewController ?? self
        dismisser.dismiss(animated: true) { [weak self] in
            self?.completion()
        }
    }
}
