//
//  OnboardingStep.swift
//  NumPad
//
//  The 5-step sequence for the interactive first-run onboarding (Onboarding 2.0 rev 3: WOW →
//  PACKS → LOOK → ENABLE → TRY IT), plus the pure auto-advance decision for the ENABLE step
//  (fires once live keyboard enablement is detected). Kept UIKit-free for unit testing, mirroring
//  OnboardingFlow.
//
//  Rev 3 (2026-07-17): the FREE PACK claim step became the PACKS showcase — it shows for every
//  install (nothing to claim, nothing entitlement-dependent), so the conditional skip routing the
//  claim step needed (`nextStep(after:freePackOfferActive:)`) is gone; containers advance via
//  plain `next`. The analytics value migrated "free_pack" → "packs" with it — the flow has never
//  shipped, so there's no historical continuity to preserve.
//

import Foundation

enum OnboardingStep: Int, CaseIterable, Equatable {
    case wow, packs, look, enable, tryIt

    /// The step after this one in declaration order, or `nil` when this is the last step — TRY IT
    /// finishes the flow through an explicit "Done" action rather than an automatic `next`.
    var next: OnboardingStep? { OnboardingStep(rawValue: rawValue + 1) }

    /// Stable analytics value for `onboarding_step_viewed` / `onboarding_skipped`.
    var analyticsValue: String {
        switch self {
        case .wow: return "wow"
        case .packs: return "packs"
        case .look: return "look"
        case .enable: return "enable"
        case .tryIt: return "try_it"
        }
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

/// Pure decision logic for the onboarding Pro timed-sale experiment (the PACKS step's purchase
/// page): a discounted Pro SKU offered for a fixed window starting the FIRST time the user sees
/// the offer. The countdown is real — the window is stamped once (`firstSeen`, persisted by the
/// caller) and never resets, so the urgency is honest and App-Store-review-safe. All state is
/// passed in, keeping this unit-testable and UIKit-free like its siblings above.
enum OnboardingProSale {
    struct State: Equatable {
        let active: Bool
        let remainingSeconds: Int

        static let inactive = State(active: false, remainingSeconds: 0)
    }

    /// - Parameters:
    ///   - enabled: the `onboarding_pro_sale_enabled` RC switch.
    ///   - productAvailable: whether StoreKit actually loaded the sale SKU — the offer NEVER
    ///     shows a price it can't sell at (SKU missing from App Store Connect, offline, …).
    ///   - firstSeen: when the user first saw the offer, or `nil` before the first sight (the
    ///     caller stamps it at first render; a nil here means the full window remains).
    ///   - windowMinutes: sale length from `firstSeen`; non-positive disables the sale outright.
    static func state(enabled: Bool, productAvailable: Bool, firstSeen: Date?,
                      windowMinutes: Int, now: Date) -> State {
        guard enabled, productAvailable, windowMinutes > 0 else { return .inactive }
        guard let firstSeen = firstSeen else {
            return State(active: true, remainingSeconds: windowMinutes * 60)
        }
        let remaining = Int((Double(windowMinutes) * 60 - now.timeIntervalSince(firstSeen)).rounded(.down))
        guard remaining > 0 else { return .inactive }
        return State(active: true, remainingSeconds: remaining)
    }

    /// "59:12" under an hour, "1:02:33" above — a live countdown label's text.
    static func countdownText(remainingSeconds: Int) -> String {
        let seconds = max(0, remainingSeconds)
        let (h, m, s) = (seconds / 3600, (seconds % 3600) / 60, seconds % 60)
        return h > 0 ? String(format: "%d:%02d:%02d", h, m, s) : String(format: "%d:%02d", m, s)
    }
}
