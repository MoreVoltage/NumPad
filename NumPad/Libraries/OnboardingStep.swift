//
//  OnboardingStep.swift
//  NumPad
//
//  The 5-step sequence for the interactive first-run onboarding (Onboarding 2.0: WOW → FREE PACK
//  → LOOK → ENABLE → TRY IT), plus the pure auto-advance decision for the ENABLE step (fires once
//  live keyboard enablement is detected). Kept UIKit-free for unit testing, mirroring
//  OnboardingFlow.
//

import Foundation

enum OnboardingStep: Int, CaseIterable, Equatable {
    case wow, freePack, look, enable, tryIt

    /// The step after this one in declaration order, or `nil` when this is the last step — TRY IT
    /// finishes the flow through an explicit "Done" action rather than an automatic `next`.
    /// Containers should advance via `nextStep(after:freePackOfferActive:)`, which also applies
    /// the FREE PACK skip.
    var next: OnboardingStep? { OnboardingStep(rawValue: rawValue + 1) }

    /// Stable analytics value for `onboarding_step_viewed` / `onboarding_skipped`.
    var analyticsValue: String {
        switch self {
        case .wow: return "wow"
        case .freePack: return "free_pack"
        case .look: return "look"
        case .enable: return "enable"
        case .tryIt: return "try_it"
        }
    }

    /// Pure advance routing for the container: the step shown after `step`, skipping FREE PACK
    /// when the claim offer isn't active (already claimed, Pro/grandfathered, RC switch off, or
    /// paywall off — see `Monetization.isFreePackClaimOfferActive`).
    static func nextStep(after step: OnboardingStep, freePackOfferActive: Bool) -> OnboardingStep? {
        guard let next = step.next else { return nil }
        if next == .freePack && !freePackOfferActive {
            return nextStep(after: next, freePackOfferActive: freePackOfferActive)
        }
        return next
    }
}

/// Pure decision for the ENABLE step: whether to celebrate and auto-advance right now.
enum OnboardingEnableStep {
    /// `alreadyAdvanced` guards a spurious repeat foreground (e.g. the user backgrounds the app
    /// again after already being auto-advanced) from re-triggering the celebration.
    static func shouldAutoAdvance(keyboardEnabled: Bool, alreadyAdvanced: Bool) -> Bool {
        keyboardEnabled && !alreadyAdvanced
    }
}
