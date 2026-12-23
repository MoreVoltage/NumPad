//
//  QwertyTapLikelihoodTests.swift
//  NumPadTests
//
//  Always-on unit tests for the tap-likelihood module (Workstream D4): Gaussian
//  math sanity, DP alignment moves, blend determinism, degenerate-input safety,
//  and the load-bearing adjacent-key discrimination case the whole workstream
//  exists for. Plus determinism/signal-placement checks for the synthetic tap
//  corpus generator these numbers will be measured on.
//

import XCTest
import CoreGraphics
@testable import NumPad

final class QwertyTapLikelihoodTests: XCTestCase {

    // MARK: - Synthetic geometry

    /// Minimal linear "keyboard": letters a, b, c, … left to right on one row,
    /// 100pt pitch, 100pt key width, centers at y = 50. Keeps DP expectations
    /// hand-computable, independent of the production layout.
    private static let gridKeyWidth: CGFloat = 100
    private static let gridLetters = Array("abcdefghij")

    private func grid(_ character: Character) -> (center: CGPoint, width: CGFloat)? {
        guard let lowered = character.lowercased().first,
              let index = Self.gridLetters.firstIndex(of: lowered) else { return nil }
        return (center: CGPoint(x: 50 + 100 * CGFloat(index), y: 50),
                width: Self.gridKeyWidth)
    }

    private func gridCenter(_ character: Character) -> CGPoint {
        grid(character)!.center
    }

    // MARK: - Per-tap Gaussian sanity

    func test_closerTapScoresHigher() {
        let center = CGPoint(x: 50, y: 50)
        let near = QwertyTapLikelihood.tapLogLikelihood(
            tap: CGPoint(x: 55, y: 52), keyCenter: center, keyWidth: 100)
        let far = QwertyTapLikelihood.tapLogLikelihood(
            tap: CGPoint(x: 90, y: 70), keyCenter: center, keyWidth: 100)
        let exact = QwertyTapLikelihood.tapLogLikelihood(
            tap: center, keyCenter: center, keyWidth: 100)
        XCTAssertEqual(exact, 0, accuracy: 1e-12, "dead-center tap is the maximum (0)")
        XCTAssertGreaterThan(near, far)
        XCTAssertGreaterThan(exact, near)
    }

    func test_anisotropyIsWiderInXThanY() {
        // Identical 20pt offset, once horizontal, once vertical: σx (1.1) > σy
        // (0.95), so the horizontal miss must be cheaper.
        let center = CGPoint(x: 50, y: 50)
        let xMiss = QwertyTapLikelihood.tapLogLikelihood(
            tap: CGPoint(x: 70, y: 50), keyCenter: center, keyWidth: 100)
        let yMiss = QwertyTapLikelihood.tapLogLikelihood(
            tap: CGPoint(x: 50, y: 70), keyCenter: center, keyWidth: 100)
        XCTAssertGreaterThan(xMiss, yMiss)
    }

    func test_firstLastTapMultiplierWidensX() {
        // The same horizontal miss is cheaper under the last-tap multiplier
        // (1.4) than under the default (1.0) — wider σx forgives more.
        let center = CGPoint(x: 50, y: 50)
        let tap = CGPoint(x: 80, y: 50)
        let plain = QwertyTapLikelihood.tapLogLikelihood(
            tap: tap, keyCenter: center, keyWidth: 100, sigmaXMultiplier: 1.0)
        let widened = QwertyTapLikelihood.tapLogLikelihood(
            tap: tap, keyCenter: center, keyWidth: 100,
            sigmaXMultiplier: QwertyTapLikelihood.lastTapSigmaXMultiplier)
        XCTAssertGreaterThan(widened, plain)
    }

    // MARK: - DP alignment

    func test_exactLengthAlignmentAtCentersScoresZero() {
        // Every tap dead-center on its letter: every match contributes exactly
        // 0 (first/last widening included — 0 offset is 0 under any σ).
        let score = QwertyTapLikelihood.wordLogLikelihood(
            word: "ab",
            taps: [gridCenter("a"), gridCenter("b")],
            letterToKeyCenter: grid(_:))
        XCTAssertEqual(score, 0, accuracy: 1e-9)
    }

    func test_oneStrayTapCostsExactlyTheSkipPenalty() {
        // Taps: a-center, far-away stray, b-center against word "ab" — the
        // optimal alignment matches both real taps (0 each) and skips the
        // stray once.
        let score = QwertyTapLikelihood.wordLogLikelihood(
            word: "ab",
            taps: [gridCenter("a"), CGPoint(x: 5000, y: 5000), gridCenter("b")],
            letterToKeyCenter: grid(_:))
        XCTAssertEqual(score, QwertyTapLikelihood.skipTapLogPenalty, accuracy: 1e-9)
    }

    func test_oneMissingTapCostsExactlyTheMissingPenalty() {
        // Word "abc" but the user only tapped a and c (dead-center): optimal
        // alignment is match, missing-tap for b, match.
        let score = QwertyTapLikelihood.wordLogLikelihood(
            word: "abc",
            taps: [gridCenter("a"), gridCenter("c")],
            letterToKeyCenter: grid(_:))
        XCTAssertEqual(score, QwertyTapLikelihood.missingTapLogPenalty, accuracy: 1e-9)
    }

    func test_unknownCharacterCostsTheNeutralConstant() {
        // A single apostrophe (no geometry) aligned against one tap: matching
        // at neutral cost (-2) beats skip+missing (-12).
        let score = QwertyTapLikelihood.wordLogLikelihood(
            word: "'",
            taps: [CGPoint(x: 123, y: 45)],
            letterToKeyCenter: grid(_:))
        XCTAssertEqual(score, QwertyTapLikelihood.neutralLogLikelihood, accuracy: 1e-9)
    }

    // MARK: - Blend

    func test_blendedRankIsDeterministic() {
        let layout = QwertyTapReferenceLayout.iPhonePortrait
        let taps = ["r", "a", "t"].map { layout.keyGeometry(of: Character($0))!.center }
        let candidates = ["eat", "rat", "fat", "oat"]
        let ranks: [String: Int] = ["eat": 400, "rat": 1500, "fat": 900, "oat": 3000]
        let first = QwertyTapLikelihood.blendedRank(
            candidates: candidates, taps: taps,
            letterToKeyCenter: layout.keyGeometry(of:),
            frequencyRank: { ranks[$0] })
        let second = QwertyTapLikelihood.blendedRank(
            candidates: candidates, taps: taps,
            letterToKeyCenter: layout.keyGeometry(of:),
            frequencyRank: { ranks[$0] })
        XCTAssertEqual(first, second)
        XCTAssertEqual(first.first, "rat", "dead-center rat taps must rank rat first")
    }

    func test_blendedRankTiesKeepIncomingOrder() {
        // Two geometry-less candidates of equal length and unknown rank score
        // identically — the sort must be stable in both incoming orders.
        let taps = [CGPoint(x: 10, y: 10), CGPoint(x: 20, y: 20)]
        let forward = QwertyTapLikelihood.blendedRank(
            candidates: ["??", "!!"], taps: taps,
            letterToKeyCenter: grid(_:), frequencyRank: { _ in nil })
        XCTAssertEqual(forward, ["??", "!!"])
        let backward = QwertyTapLikelihood.blendedRank(
            candidates: ["!!", "??"], taps: taps,
            letterToKeyCenter: grid(_:), frequencyRank: { _ in nil })
        XCTAssertEqual(backward, ["!!", "??"])
    }

    // MARK: - Degenerate inputs

    func test_emptyTapsReturnInputOrderUnchanged() {
        let candidates = ["zebra", "apple", "mango"]
        let ranked = QwertyTapLikelihood.blendedRank(
            candidates: candidates, taps: [],
            letterToKeyCenter: grid(_:), frequencyRank: { _ in 0 })
        XCTAssertEqual(ranked, candidates)
    }

    func test_emptyCandidatesReturnEmpty() {
        let ranked = QwertyTapLikelihood.blendedRank(
            candidates: [], taps: [CGPoint(x: 1, y: 1)],
            letterToKeyCenter: grid(_:), frequencyRank: { _ in 0 })
        XCTAssertTrue(ranked.isEmpty)
    }

    func test_degenerateInputsNeverProduceNaN() {
        XCTAssertEqual(QwertyTapLikelihood.wordLogLikelihood(
            word: "", taps: [], letterToKeyCenter: grid(_:)), 0)
        let emptyWord = QwertyTapLikelihood.wordLogLikelihood(
            word: "", taps: [CGPoint(x: 1, y: 1)], letterToKeyCenter: grid(_:))
        XCTAssertEqual(emptyWord, QwertyTapLikelihood.skipTapLogPenalty, accuracy: 1e-9)
        let emptyTaps = QwertyTapLikelihood.wordLogLikelihood(
            word: "ab", taps: [], letterToKeyCenter: grid(_:))
        XCTAssertEqual(emptyTaps, 2 * QwertyTapLikelihood.missingTapLogPenalty, accuracy: 1e-9)

        // Hostile numerics: non-finite tap, zero-width key, non-finite λ.
        let infiniteTap = QwertyTapLikelihood.tapLogLikelihood(
            tap: CGPoint(x: .infinity, y: .nan),
            keyCenter: CGPoint(x: 50, y: 50), keyWidth: 100)
        XCTAssertEqual(infiniteTap, QwertyTapLikelihood.neutralLogLikelihood)
        let zeroWidth = QwertyTapLikelihood.tapLogLikelihood(
            tap: CGPoint(x: 1, y: 1), keyCenter: CGPoint(x: 50, y: 50), keyWidth: 0)
        XCTAssertEqual(zeroWidth, QwertyTapLikelihood.neutralLogLikelihood)
        let ranked = QwertyTapLikelihood.blendedRank(
            candidates: ["ab", "ba"],
            taps: [CGPoint(x: .infinity, y: 0), CGPoint(x: 0, y: .nan)],
            letterToKeyCenter: grid(_:),
            frequencyRank: { _ in nil },
            lambda: .nan)
        XCTAssertEqual(Set(ranked), Set(["ab", "ba"]), "no candidate may be lost to NaN")
    }

    // MARK: - Adjacent-key discrimination (the whole point)

    func test_tapBetweenEAndRBiasedTowardRRanksRatOverEat() {
        // "rat"-intent on the real reference layout: the first tap lands 70%
        // of the way from the e|r key boundary toward r (deep in r's key but
        // with residual mass toward e); a & t taps are dead-center. Despite a
        // frequency prior favoring "eat" (rank 800 vs 1600 — one full Zipf
        // octave), the blend must rank "rat" first. A string-space reranker
        // cannot make this call: it sees only the typed letter.
        let layout = QwertyTapReferenceLayout.iPhonePortrait
        let e = layout.keyGeometry(of: "e")!.center
        let r = layout.keyGeometry(of: "r")!.center
        let boundary = CGPoint(x: (e.x + r.x) / 2, y: (e.y + r.y) / 2)
        let firstTap = CGPoint(x: boundary.x + 0.7 * (r.x - boundary.x),
                               y: boundary.y + 0.7 * (r.y - boundary.y))
        let taps = [firstTap,
                    layout.keyGeometry(of: "a")!.center,
                    layout.keyGeometry(of: "t")!.center]
        let ranks: [String: Int] = ["eat": 800, "rat": 1600]

        let ranked = QwertyTapLikelihood.blendedRank(
            candidates: ["eat", "rat"],   // prior-favored word first
            taps: taps,
            letterToKeyCenter: layout.keyGeometry(of:),
            frequencyRank: { ranks[$0] })
        XCTAssertEqual(ranked, ["rat", "eat"])

        // Control: with the first tap dead-center on e, "eat" must win — the
        // spatial channel must cut both ways, not blanket-boost rare words.
        let controlRanked = QwertyTapLikelihood.blendedRank(
            candidates: ["eat", "rat"],
            taps: [e,
                   layout.keyGeometry(of: "a")!.center,
                   layout.keyGeometry(of: "t")!.center],
            letterToKeyCenter: layout.keyGeometry(of:),
            frequencyRank: { ranks[$0] })
        XCTAssertEqual(controlRanked, ["eat", "rat"])
    }

    // MARK: - Reference layout + generator (the corpus these numbers ride on)

    func test_referenceLayoutMapsAllTwentySixLetters() {
        let layout = QwertyTapReferenceLayout.iPhonePortrait
        XCTAssertEqual(layout.letterCount, 26)
        // Spot-check row membership: q top-left of a, z below-right of a.
        let q = layout.keyGeometry(of: "q")!.center
        let a = layout.keyGeometry(of: "a")!.center
        let z = layout.keyGeometry(of: "z")!.center
        XCTAssertLessThan(q.y, a.y)
        XCTAssertLessThan(a.y, z.y)
        XCTAssertLessThan(q.x, a.x)
        XCTAssertLessThan(a.x, z.x)
    }

    func test_generatorIsDeterministicForAGivenSeed() {
        let pairs = [QwertyEvalCorpus.Pair(typed: "teh", intended: "the"),
                     QwertyEvalCorpus.Pair(typed: "wprd", intended: "word")]
        let first = QwertyTapCorpusGenerator.samples(pairs: pairs)
        let second = QwertyTapCorpusGenerator.samples(pairs: pairs)
        XCTAssertEqual(first.count, second.count)
        for (a, b) in zip(first, second) {
            XCTAssertEqual(a.typed, b.typed)
            XCTAssertEqual(a.intended, b.intended)
            XCTAssertEqual(a.taps, b.taps, "same seed must reproduce identical taps")
        }
    }

    func test_generatorSkipsPairsWithNonLetterTypedCharacters() {
        let pairs = [QwertyEvalCorpus.Pair(typed: "dont'", intended: "don't"),
                     QwertyEvalCorpus.Pair(typed: "teh", intended: "the")]
        let samples = QwertyTapCorpusGenerator.samples(pairs: pairs)
        XCTAssertEqual(samples.map(\.typed), ["teh"])
        XCTAssertEqual(samples[0].taps.count, 3, "one tap per typed character")
    }

    func test_generatorPlacesAdjacentSubstitutionTapsBetweenTheTwoKeys() {
        // typed "car" / intended "cat": r and t are horizontal neighbors, so
        // the final tap must carry the injected between-keys signal, biased
        // toward the TYPED key (r). Averaged over replicas so per-tap noise
        // (σ-scaled, deterministic) cannot flip the geometry check.
        let layout = QwertyTapReferenceLayout.iPhonePortrait
        let pair = QwertyEvalCorpus.Pair(typed: "car", intended: "cat")
        let replicas = 400.0
        let samples = QwertyTapCorpusGenerator.samples(
            pairs: Array(repeating: pair, count: Int(replicas)))
        XCTAssertEqual(samples.count, Int(replicas))

        let r = layout.keyGeometry(of: "r")!.center
        let t = layout.keyGeometry(of: "t")!.center
        let meanX = samples.map { Double($0.taps[2].x) }.reduce(0, +) / replicas
        let lowerX = Double(min(r.x, t.x))
        let upperX = Double(max(r.x, t.x))
        XCTAssertGreaterThan(meanX, lowerX, "mean tap must sit between the two key centers")
        XCTAssertLessThan(meanX, upperX, "mean tap must sit between the two key centers")
        XCTAssertLessThan(abs(meanX - Double(r.x)), abs(meanX - Double(t.x)),
                          "the between-keys tap is biased toward the TYPED key")

        // Non-substitution taps carry the Henze offset prior: the mean of the
        // 'c' taps sits near c-center + (+2, +2). Tolerances sized for the
        // sample mean's standard error (sigma_x ~= 22pt / sqrt(400) ~= 1.1pt),
        // and the whole check is deterministic for the pinned seed anyway.
        let c = layout.keyGeometry(of: "c")!.center
        let meanCX = samples.map { Double($0.taps[0].x) }.reduce(0, +) / replicas
        let meanCY = samples.map { Double($0.taps[0].y) }.reduce(0, +) / replicas
        XCTAssertEqual(meanCX, Double(c.x) + 2.0, accuracy: 6.0)
        XCTAssertEqual(meanCY, Double(c.y) + 2.0, accuracy: 6.0)
        XCTAssertGreaterThan(meanCX, Double(c.x) - 2.0)
        XCTAssertGreaterThan(meanCY, Double(c.y) - 2.0)
    }
}
