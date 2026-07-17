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

    /// What the ENABLE step shows, driven purely by how many times the user has returned to the
    /// app from Settings without having enabled the keyboard yet (the "no-luck ladder" — plan
    /// `docs/plans/2026-07-16-onboarding-spectacle-plan.md` §3 step 4 / §5). Only returns that
    /// followed an explicit "Open Settings" / "Try again" tap count as an attempt — a return with
    /// no such tap (e.g. the user just switched apps and back) must not advance the ladder, which
    /// is why the caller tracks that separately rather than folding it into this pure function.
    enum Presentation: Equatable {
        /// First visit: the animated Settings walkthrough loop (or its static Reduce Motion
        /// fallback).
        case walkthrough
        /// Returned once without enabling: slowed down, explicit numbered 1/2/3 steps.
        case numberedSteps
        /// Returned twice or more without enabling: the full instructions content (header, steps,
        /// footer) rendered inline.
        case fullGuide
    }

    /// Pure ladder transition. Negative `attempts` can't happen in practice but is treated as 0
    /// (repo convention: validate defensively at the boundary rather than trust the caller).
    static func presentation(afterUnenabledReturns attempts: Int) -> Presentation {
        switch max(attempts, 0) {
        case 0: return .walkthrough
        case 1: return .numberedSteps
        default: return .fullGuide
        }
    }
}
