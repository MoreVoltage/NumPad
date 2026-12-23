//
//  QwertyTapLikelihood.swift
//  NumPad
//
//  Tap-constellation likelihood scoring for correction candidates (research doc
//  2026-08-15-native-parity-and-adaptive-typing.md §2.2 / §4-P1): per-tap
//  anisotropic Gaussian log-likelihood over recorded tap points, a small
//  Needleman-Wunsch-style alignment to a candidate word's key sequence, and a
//  log-space blend with the frequency prior.
//
//  HARNESS-FIRST: this module is NOT wired into any production path. It exists
//  so the offline eval harness (QwertyTapLikelihoodHarnessTests) can measure the
//  P1 gate (+5pp top-1 on the tap corpus, ≤2ms p95, zero string-corpus
//  regression) before any integration decision is taken.
//
//  Deliberately geometry-agnostic: callers inject a
//  `(Character) -> (center: CGPoint, width: CGFloat)?` closure, so the module
//  never imports layout code and works for any device mode / any future
//  personalized key centers (P2 upgrades the centers, not this math).
//
//  ANCHORING POLICY LIVES ELSEWHERE. The "typed valid word is never overridden"
//  guardrail (Gunawardana et al., IUI 2010) is the evaluator's job — this module
//  only scores and sorts the candidates it is handed. It must never be given
//  authority over whether a correction applies.
//
//  Pure Foundation + CoreGraphics; no allocations beyond two reusable DP rows
//  and the per-word key-geometry hoist — it may eventually ship inside the
//  memory-capped keyboard extension.
//

import Foundation
import CoreGraphics

enum QwertyTapLikelihood {

    // MARK: - Model constants

    /// Base spatial spread as a fraction of key width. LatinIME's shipped floor
    /// is 0.37 (proximity_info_params.cpp); 0.45 is the harness default and
    /// values are clamped to the sweep range below so a bad caller can never
    /// produce a degenerate (zero/negative) sigma.
    static let defaultSigmaBase = 0.45
    static let sigmaBaseRange = 0.37...0.6

    /// Anisotropy: horizontal misses are more likely than vertical ones, so
    /// σx = s·W·1.1 and σy = s·W·0.95 (LatinIME proximity_info_params.cpp key
    /// axis weights, as catalogued in research doc 2026-08-15 §2.2 — X weight
    /// 1.1, Y weight 0.95, over key width W).
    static let sigmaXAnisotropy = 1.1
    static let sigmaYAnisotropy = 0.95

    /// The first and last taps of a word are sloppier (finger travel onto and
    /// off of the keyboard): LatinIME widens σx for them. First-tap multiplier
    /// 1.25, last-tap multiplier 1.4 (same source as above). A one-tap word is
    /// simultaneously first and last; it takes the larger (last) multiplier.
    static let firstTapSigmaXMultiplier = 1.25
    static let lastTapSigmaXMultiplier = 1.4

    /// Per-tap log-likelihood is -0.5·d + const with
    /// d = (dx/σx)² + (dy/σy)². The additive constant is -log(2π·σx·σy); it
    /// depends only on the sigmas, and since every letter key shares one width
    /// (W) on the QWERTY grid, the constant is identical for every candidate
    /// letter at a given tap index and CANCELS in candidate comparisons — so it
    /// is dropped entirely. (If keys of differing widths ever compete, revisit.)
    ///
    /// Alignment penalties, in the same log-likelihood currency:
    /// - `skipTapLogPenalty`: a recorded tap consumes no candidate letter (the
    ///   user inserted a stray tap).
    /// - `missingTapLogPenalty`: a candidate letter has no recorded tap (the
    ///   user omitted a tap).
    /// -6.0 each ≈ a tap landing ~3.5 combined sigmas from the key center —
    /// costly enough that alignment prefers matching real taps, cheap enough
    /// that a single insertion/deletion doesn't bury an otherwise-perfect
    /// candidate.
    static let skipTapLogPenalty = -6.0
    static let missingTapLogPenalty = -6.0

    /// Candidate characters with no key geometry (apostrophes, accented
    /// letters) contribute this neutral per-tap log-likelihood: worse than a
    /// clean hit (~-0.1) but far better than a skip/miss, so an apostrophe
    /// neither rewards nor sinks a candidate.
    static let neutralLogLikelihood = -2.0

    /// Blend weight default for `score = spatial + λ·log(frequencyPrior)`.
    /// λ=1.0 treats the Zipf prior and the spatial channel as equally credible;
    /// the harness sweeps {0.5, 1.0, 2.0}.
    static let defaultLambda = 1.0

    /// Frequency prior from a lexicon rank via the Zipf approximation
    /// P(word) ∝ 1/(rank+1), i.e. log-prior = -log(rank+1) up to an additive
    /// constant that cancels across candidates. Unknown words take this
    /// pessimistic pseudo-rank — one power of two past the lexicon's UInt16
    /// rank ceiling (65,535), so unknown always scores below any known word on
    /// the prior channel without going to -infinity.
    static let unknownWordPseudoRank = 131_072

    // MARK: - Per-tap model

    /// Log-likelihood (up to the dropped constant — see `skipTapLogPenalty`
    /// doc) of `tap` given an intended key at `keyCenter` with width
    /// `keyWidth`. `sigmaXMultiplier` widens σx for first/last taps.
    /// Non-finite inputs or a degenerate key width return
    /// `neutralLogLikelihood` — never NaN.
    static func tapLogLikelihood(tap: CGPoint,
                                 keyCenter: CGPoint,
                                 keyWidth: CGFloat,
                                 sigmaBase: Double = defaultSigmaBase,
                                 sigmaXMultiplier: Double = 1.0) -> Double {
        let width = Double(keyWidth)
        guard width > 0, width.isFinite,
              tap.x.isFinite, tap.y.isFinite,
              keyCenter.x.isFinite, keyCenter.y.isFinite else {
            return neutralLogLikelihood
        }
        let s = clampedSigmaBase(sigmaBase)
        let sigmaX = s * width * sigmaXAnisotropy * max(sigmaXMultiplier, 1.0)
        let sigmaY = s * width * sigmaYAnisotropy
        let dx = Double(tap.x - keyCenter.x) / sigmaX
        let dy = Double(tap.y - keyCenter.y) / sigmaY
        return -0.5 * (dx * dx + dy * dy)
    }

    // MARK: - Word scoring (tap-sequence alignment)

    /// Aligns `word`'s letters against the recorded `taps` with a small
    /// Needleman-Wunsch-style DP and returns the total spatial log-likelihood
    /// of the best alignment.
    ///
    /// Moves: match (tap i ↔ letter j, cost = per-tap Gaussian log-likelihood
    /// of letter j's key at tap i), skip-tap (tap consumed, no letter —
    /// `skipTapLogPenalty`), missing-tap (letter consumed, no tap —
    /// `missingTapLogPenalty`). Maximizes total log-likelihood.
    ///
    /// Degenerate cases: empty `taps` AND empty word → 0; empty `taps` with a
    /// non-empty word → all letters missing; empty word with taps → all taps
    /// skipped. Always finite, never NaN.
    static func wordLogLikelihood(
        word: String,
        taps: [CGPoint],
        letterToKeyCenter: (Character) -> (center: CGPoint, width: CGFloat)?,
        sigmaBase: Double = defaultSigmaBase) -> Double {

        // Hoist geometry once per word; the DP inner loop is pure arithmetic.
        // nil = no geometry for that character → neutral cost per tap.
        let letterGeometry: [(center: CGPoint, width: CGFloat)?] =
            word.map { letterToKeyCenter($0) }
        let letterCount = letterGeometry.count
        let tapCount = taps.count

        if tapCount == 0 { return Double(letterCount) * missingTapLogPenalty }
        if letterCount == 0 { return Double(tapCount) * skipTapLogPenalty }

        // First/last σx multipliers per tap index (LatinIME; single-tap words
        // take the larger last-tap multiplier).
        func sigmaXMultiplier(forTapIndex index: Int) -> Double {
            if index == tapCount - 1 { return lastTapSigmaXMultiplier }
            if index == 0 { return firstTapSigmaXMultiplier }
            return 1.0
        }

        // Two-row rolling DP: previous = row for i-1 taps, current = row for i.
        // dp[i][j] = best log-likelihood aligning first i taps to first j letters.
        var previous = [Double](repeating: 0, count: letterCount + 1)
        var current = [Double](repeating: 0, count: letterCount + 1)
        for j in 1...letterCount { previous[j] = Double(j) * missingTapLogPenalty }

        for i in 1...tapCount {
            let tap = taps[i - 1]
            let multiplier = sigmaXMultiplier(forTapIndex: i - 1)
            current[0] = Double(i) * skipTapLogPenalty
            for j in 1...letterCount {
                let matchCost: Double
                if let geometry = letterGeometry[j - 1] {
                    matchCost = tapLogLikelihood(tap: tap,
                                                 keyCenter: geometry.center,
                                                 keyWidth: geometry.width,
                                                 sigmaBase: sigmaBase,
                                                 sigmaXMultiplier: multiplier)
                } else {
                    matchCost = neutralLogLikelihood
                }
                current[j] = max(previous[j - 1] + matchCost,        // match
                                 max(previous[j] + skipTapLogPenalty, // skip tap
                                     current[j - 1] + missingTapLogPenalty)) // missing tap
            }
            swap(&previous, &current)
        }
        return previous[letterCount]
    }

    // MARK: - Blend

    /// `score(candidate) = spatialLogLikelihood + λ·log(frequencyPrior)`,
    /// candidates returned best-first. The frequency prior is Zipf over
    /// `frequencyRank` (0 = most frequent; nil = unknown →
    /// `unknownWordPseudoRank`); λ defaults to `defaultLambda` (1.0).
    ///
    /// Numerically safe by construction: empty `candidates` → []; a non-finite
    /// λ falls back to the default; and empty `taps` returns the input order
    /// unchanged — with no spatial evidence this module has nothing to add,
    /// and re-sorting by prior alone would usurp the caller's existing
    /// frequency policy.
    ///
    /// Stable: equal scores keep the incoming order. Anchoring (typed valid
    /// word never overridden, direct core hits protected) is the CALLER's
    /// policy, applied outside this function — see the header note.
    static func blendedRank(
        candidates: [String],
        taps: [CGPoint],
        letterToKeyCenter: (Character) -> (center: CGPoint, width: CGFloat)?,
        frequencyRank: (String) -> Int?,
        lambda: Double = defaultLambda,
        sigmaBase: Double = defaultSigmaBase) -> [String] {

        guard !candidates.isEmpty, !taps.isEmpty else { return candidates }
        let safeLambda = lambda.isFinite ? lambda : defaultLambda

        let scored = candidates.enumerated().map { entry -> (index: Int, word: String, score: Double) in
            let spatial = wordLogLikelihood(word: entry.element,
                                            taps: taps,
                                            letterToKeyCenter: letterToKeyCenter,
                                            sigmaBase: sigmaBase)
            let rank = frequencyRank(entry.element) ?? unknownWordPseudoRank
            let logPrior = -log(Double(max(rank, 0) + 1))
            return (index: entry.offset,
                    word: entry.element,
                    score: spatial + safeLambda * logPrior)
        }
        return scored
            .sorted { lhs, rhs in
                guard lhs.score != rhs.score else { return lhs.index < rhs.index }
                return lhs.score > rhs.score
            }
            .map(\.word)
    }

    // MARK: - Internals

    private static func clampedSigmaBase(_ value: Double) -> Double {
        guard value.isFinite else { return defaultSigmaBase }
        return min(max(value, sigmaBaseRange.lowerBound), sigmaBaseRange.upperBound)
    }
}
