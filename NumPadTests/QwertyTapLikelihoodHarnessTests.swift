//
//  QwertyTapLikelihoodHarnessTests.swift
//  NumPadTests
//
//  Workstream D3: offline eval arm for tap-likelihood scoring (research doc
//  2026-08-15-native-parity-and-adaptive-typing.md §4-P1, §7). Two arms over
//  the synthetic tap corpus built from the wiki typo pairs:
//
//    baseline — the SHIPPED evaluator's candidate ordering
//               (`QwertyProductionCorrectionEvaluator.rankedGuesses`, exactly
//               the production pipeline: frequency rerank + augment-last)
//    tap-blend — the SAME candidate lists re-ranked by
//               `QwertyTapLikelihood.blendedRank` with the recorded taps
//
//  Same-candidates design is deliberate: the arm can only measure the VALUE OF
//  THE TAP CHANNEL, never a different candidate generator.
//
//  GATED OFF in normal suite runs (exactly like QwertyEvalHarnessTests):
//  every test skips unless QWERTY_EVAL=1 is in the environment. xcodebuild
//  forwards TEST_RUNNER_-prefixed variables:
//      xcodebuild test ... TEST_RUNNER_QWERTY_EVAL=1
//
//  The harness MEASURES and prints a verdict line against the pre-registered
//  P1 gate; it does not fail the build on a gate miss. Assertions are guards
//  only (corpus non-empty, lexicon loaded, every arm ran every sample, the
//  tap module untouched by the string-corpus baseline pass).
//
//  Pre-registered gate (§4-P1): arm top-1 ≥ baseline top-1 + 5pp on the tap
//  corpus AND the string-corpora baseline ordering untouched (the module is
//  never invoked there — asserted via the call counter below) AND arm scoring
//  p95 ≤ 2ms per word.
//

import UIKit
import XCTest
@testable import NumPad

final class QwertyTapLikelihoodHarnessTests: XCTestCase {

    // MARK: - Pre-registered gate constants

    /// Arm must beat baseline top-1 by at least this many percentage points.
    private static let gateTop1DeltaPP = 5.0
    /// Arm scoring (blendedRank only) p95 budget per word, milliseconds.
    private static let gateP95BudgetMs = 2.0

    /// Sweep grids (defaults marked in the report).
    private static let sigmaSweep = [0.37, 0.45, 0.5, 0.6]
    private static let lambdaSweep = [0.5, 1.0, 2.0]

    private static let topWindow = 3
    private static let warmupCallCount = 50
    private static let medianQuantile = 0.5
    private static let tailQuantile = 0.95
    private static let nanosecondsPerMillisecond = 1_000_000.0
    /// String-corpus untouched re-verification sample (determinism recheck).
    private static let untouchedRecheckCount = 200

    // MARK: - Tap-module call accounting

    /// Every harness invocation of the tap module routes through
    /// `scoredBlendedRank`, which increments this counter. The string-corpus
    /// baseline pass asserts the counter did not move — the "baseline corpora
    /// ordering untouched" leg of the gate. (The module is pure and unwired in
    /// production, so harness calls are the only possible calls.)
    private static var tapModuleCalls = 0

    private func scoredBlendedRank(candidates: [String],
                                   taps: [CGPoint],
                                   layout: QwertyTapReferenceLayout,
                                   lexicon: QwertyFrequencyLexicon,
                                   lambda: Double,
                                   sigmaBase: Double) -> (ranked: [String], milliseconds: Double) {
        Self.tapModuleCalls += 1
        let start = DispatchTime.now()
        let ranked = QwertyTapLikelihood.blendedRank(
            candidates: candidates,
            taps: taps,
            letterToKeyCenter: layout.keyGeometry(of:),
            frequencyRank: lexicon.rank(of:),
            lambda: lambda,
            sigmaBase: sigmaBase)
        let end = DispatchTime.now()
        return (ranked,
                Double(end.uptimeNanoseconds - start.uptimeNanoseconds)
                    / Self.nanosecondsPerMillisecond)
    }

    // MARK: - The harness

    func testTapLikelihoodArmVsShippedBaseline() throws {
        try XCTSkipUnless(ProcessInfo.processInfo.environment["QWERTY_EVAL"] == "1",
                          "Eval harness: run with TEST_RUNNER_QWERTY_EVAL=1")

        let bundle = Bundle(for: QwertyTapLikelihoodHarnessTests.self)
        let lexicon = QwertyFrequencyLexicon(bundled: bundle)
        XCTAssertNotNil(lexicon.rank(of: "the"),
                        "qwerty_lexicon_en.bin absent/unreadable in the NumPadTests bundle")
        let corpus = try XCTUnwrap(
            QwertyEvalCorpus(bundledTSV: "typos_wiki_en", bundle: bundle),
            "typos_wiki_en.tsv missing from the test bundle")
        XCTAssertFalse(corpus.pairs.isEmpty, "typos_wiki_en.tsv parsed to zero pairs")

        let evaluator = QwertyProductionCorrectionEvaluator(
            checker: QwertySystemSpellChecker(),
            frequencyLexicon: lexicon)
        let layout = QwertyTapReferenceLayout.iPhonePortrait
        XCTAssertEqual(layout.letterCount, 26, "reference layout must map all 26 letters")

        // Warm-up: UITextChecker's one-off dictionary-load cost must never
        // land inside a timed window.
        for pair in corpus.pairs.prefix(Self.warmupCallCount) {
            _ = evaluator.evaluate(word: pair.typed)
        }

        // ---- PHASE 1: string-corpus baseline (NO taps anywhere) ------------
        // This is the regression-floor pass: the shipped evaluator over the
        // wiki string corpus, with the tap module provably out of the loop.
        let callsBeforeBaseline = Self.tapModuleCalls
        var baselineCandidates: [[String]] = []
        var baselineEvaluateMs: [Double] = []
        baselineCandidates.reserveCapacity(corpus.pairs.count)
        for pair in corpus.pairs {
            let start = DispatchTime.now()
            let evaluation = evaluator.evaluate(word: pair.typed)
            let end = DispatchTime.now()
            baselineCandidates.append(evaluation.rankedGuesses)
            baselineEvaluateMs.append(
                Double(end.uptimeNanoseconds - start.uptimeNanoseconds)
                    / Self.nanosecondsPerMillisecond)
        }
        XCTAssertEqual(baselineCandidates.count, corpus.pairs.count,
                       "baseline did not run every wiki pair")
        let stringCorpusUntouchedDuringBaseline =
            Self.tapModuleCalls == callsBeforeBaseline
        XCTAssertTrue(stringCorpusUntouchedDuringBaseline,
                      "tap module was invoked during the string-corpus baseline pass")

        // ---- PHASE 2: tap corpus ------------------------------------------
        let samples = QwertyTapCorpusGenerator.cachedStandardSamples(pairs: corpus.pairs)
        XCTAssertGreaterThan(samples.count, 1000,
                             "tap corpus degenerated — generator skipped almost everything")

        // Index baseline candidate lists by typed word for the tap subset
        // (generator skips apostrophe pairs, so indices don't line up 1:1).
        var candidatesByTyped: [String: [String]] = [:]
        for (index, pair) in corpus.pairs.enumerated() {
            candidatesByTyped[pair.typed] = baselineCandidates[index]
        }

        struct ArmTally {
            var top1 = 0
            var top3 = 0
            var scored = 0
            var timesMs: [Double] = []
        }
        var baselineTally = ArmTally()
        var armTally = ArmTally()
        var intendedInCandidates = 0

        for sample in samples {
            let candidates = candidatesByTyped[sample.typed] ?? []
            let baselineWindow = candidates.prefix(Self.topWindow).map { $0.lowercased() }
            baselineTally.scored += 1
            if baselineWindow.first == sample.intended { baselineTally.top1 += 1 }
            if baselineWindow.contains(sample.intended) { baselineTally.top3 += 1 }
            if candidates.contains(where: { $0.lowercased() == sample.intended }) {
                intendedInCandidates += 1
            }

            let (ranked, milliseconds) = scoredBlendedRank(
                candidates: candidates,
                taps: sample.taps,
                layout: layout,
                lexicon: lexicon,
                lambda: QwertyTapLikelihood.defaultLambda,
                sigmaBase: QwertyTapLikelihood.defaultSigmaBase)
            let armWindow = ranked.prefix(Self.topWindow).map { $0.lowercased() }
            armTally.scored += 1
            armTally.timesMs.append(milliseconds)
            if armWindow.first == sample.intended { armTally.top1 += 1 }
            if armWindow.contains(sample.intended) { armTally.top3 += 1 }
        }
        XCTAssertEqual(armTally.scored, samples.count, "arm did not score every sample")
        XCTAssertEqual(baselineTally.scored, samples.count,
                       "baseline did not score every sample")

        // ---- PHASE 3: string corpus still untouched -----------------------
        // Re-evaluate a deterministic sample of wiki pairs AFTER the arm ran
        // and require byte-identical candidate ordering — the arm can have no
        // side channel into the shipped pipeline (it is pure; this guards the
        // harness's own bookkeeping too).
        for (index, pair) in corpus.pairs.prefix(Self.untouchedRecheckCount).enumerated() {
            let recheck = evaluator.evaluate(word: pair.typed).rankedGuesses
            XCTAssertEqual(recheck, baselineCandidates[index],
                           "string-corpus ordering changed after the tap arm ran (\(pair.typed))")
        }

        // ---- Report --------------------------------------------------------
        let baselineTop1 = percent(baselineTally.top1, of: baselineTally.scored)
        let armTop1 = percent(armTally.top1, of: armTally.scored)
        let deltaPP = armTop1 - baselineTop1
        let armP50 = percentile(armTally.timesMs, Self.medianQuantile)
        let armP95 = percentile(armTally.timesMs, Self.tailQuantile)
        let basePipelineP50 = percentile(baselineEvaluateMs, Self.medianQuantile)
        let basePipelineP95 = percentile(baselineEvaluateMs, Self.tailQuantile)

        var report = "# Tap-likelihood eval arm (Workstream D)\n\n"
        report += "Corpus: synthetic tap corpus from `typos_wiki_en` "
        report += "(\(samples.count) of \(corpus.pairs.count) pairs; skipped pairs contain "
        report += "non-letter-layer characters). Generation: s=0.5, Henze +2px down-right "
        report += "offset, 2% outliers, adjacent-substitution taps placed 65% toward the "
        report += "typed key, seed 20260815. Reference layout: iPhone portrait 390×216.\n\n"
        report += "Candidate ceiling: intended word present in the shipped candidate list "
        report += "for \(String(format: "%.1f%%", percent(intendedInCandidates, of: samples.count))) "
        report += "of samples — neither arm can exceed this (same-candidates design).\n\n"
        report += "| arm | top-1 | top-3 | scoring p50 ms | scoring p95 ms |\n"
        report += "|---|---|---|---|---|\n"
        report += String(format: "| baseline (shipped evaluator ordering) | %.1f%% | %.1f%% | %.3f¹ | %.3f¹ |\n",
                         baselineTop1,
                         percent(baselineTally.top3, of: baselineTally.scored),
                         basePipelineP50, basePipelineP95)
        report += String(format: "| tap-blend (s=%.2f, λ=%.1f) | %.1f%% | %.1f%% | %.3f² | %.3f² |\n",
                         QwertyTapLikelihood.defaultSigmaBase,
                         QwertyTapLikelihood.defaultLambda,
                         armTop1,
                         percent(armTally.top3, of: armTally.scored),
                         armP50, armP95)
        report += "\n¹ full `evaluate` call incl. UITextChecker — the cost production "
        report += "already pays. ² `blendedRank` only — the ADDED cost the ≤2ms gate "
        report += "budgets (monotonic DispatchTime around the scoring call alone).\n"
        print(report)

        // ---- Gate verdict --------------------------------------------------
        let accuracyLeg = deltaPP >= Self.gateTop1DeltaPP
        let untouchedLeg = stringCorpusUntouchedDuringBaseline
        let latencyLeg = armP95 <= Self.gateP95BudgetMs
        let verdict = (accuracyLeg && untouchedLeg && latencyLeg) ? "PASS" : "FAIL"
        print(String(
            format: "TAP-GATE %@ — arm top-1 %.1f%% vs baseline %.1f%% (%+.1fpp, need ≥ +%.1fpp: %@); "
                + "string-corpora untouched (0 module calls in baseline pass): %@; "
                + "arm scoring p95 %.3fms (need ≤ %.1fms: %@)",
            verdict, armTop1, baselineTop1, deltaPP, Self.gateTop1DeltaPP,
            accuracyLeg ? "PASS" : "FAIL",
            untouchedLeg ? "PASS" : "FAIL",
            armP95, Self.gateP95BudgetMs,
            latencyLeg ? "PASS" : "FAIL"))

        // ---- Sweep: s × λ (same style as the eval-baseline doc's sweeps) ---
        var sweep = "\n## Tap-blend top-1 sweep (tap corpus, \(samples.count) samples; "
        sweep += "defaults marked *)\n\n"
        sweep += "| s \\ λ |" + Self.lambdaSweep.map {
            String(format: " %.1f%@ |", $0, $0 == QwertyTapLikelihood.defaultLambda ? "*" : "")
        }.joined() + "\n"
        sweep += "|---|" + Self.lambdaSweep.map { _ in "---|" }.joined() + "\n"
        for sigma in Self.sigmaSweep {
            let marker = sigma == QwertyTapLikelihood.defaultSigmaBase ? "*" : ""
            var row = String(format: "| %.2f%@ |", sigma, marker)
            for lambda in Self.lambdaSweep {
                var hits = 0
                for sample in samples {
                    let candidates = candidatesByTyped[sample.typed] ?? []
                    let (ranked, _) = scoredBlendedRank(
                        candidates: candidates,
                        taps: sample.taps,
                        layout: layout,
                        lexicon: lexicon,
                        lambda: lambda,
                        sigmaBase: sigma)
                    if ranked.first?.lowercased() == sample.intended { hits += 1 }
                }
                row += String(format: " %.1f%% |", percent(hits, of: samples.count))
            }
            sweep += row + "\n"
        }
        sweep += "\nSweep reuses the cached shipped-evaluator candidate lists — it varies "
        sweep += "only the tap-blend parameters, so cells are directly comparable to the "
        sweep += "arm row above. Baseline rows are unaffected by construction.\n"
        print(sweep)
    }

    // MARK: - Helpers

    private func percent(_ hits: Int, of total: Int) -> Double {
        total == 0 ? 0 : Double(hits) / Double(total) * 100.0
    }

    /// Same linear-index-rounding convention as QwertyEvalHarnessTests.
    private func percentile(_ values: [Double], _ quantile: Double) -> Double {
        guard !values.isEmpty else { return 0 }
        let sorted = values.sorted()
        let index = Int((Double(sorted.count - 1) * quantile).rounded())
        return sorted[index]
    }
}
