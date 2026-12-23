//
//  QwertyTapCorpusGenerator.swift
//  NumPadTests
//
//  Synthetic tap-coordinate corpus for the tap-likelihood eval arm (research
//  doc 2026-08-15-native-parity-and-adaptive-typing.md §7, Workstream D2):
//  turns the committed wiki typo pairs into (intended, typed, taps) triples by
//  simulating WHERE on a reference iPhone-portrait layout the typed string's
//  taps landed.
//
//  TEST TARGET ONLY — never the app or Keyboard extension. Nothing here is
//  written to disk: generation is deterministic (seeded SplitMix64, inline —
//  Foundation's RNG is not seedable) so the corpus is reproduced identically
//  on every run, and the harness memoizes one generation per process.
//
//  The injected signal (what tap-likelihood can exploit and string rerank
//  cannot): where typed differs from intended by an ADJACENT-KEY SUBSTITUTION,
//  the tap is placed BETWEEN the two key centers, biased toward the typed key
//  — the string decoder sees only the typed letter, but the tap point still
//  carries mass toward the intended key. All other taps get Gaussian noise
//  from the same anisotropic model as the scorer (s = 0.5), a global
//  down-right offset prior (~+2px, Henze MobileHCI 2011 population skew), and
//  occasional per-tap outliers.
//

import UIKit
import CoreGraphics
@testable import NumPad

// MARK: - Reference layout

/// Programmatic letter-key center/frame lookup on a fixed reference iPhone
/// portrait canvas, derived from the production geometry source of truth
/// (`QwertyLayout` rows + `QwertyLayoutGeometry.layout`), so generated taps and
/// scored likelihoods share one physical model. Pinned reference: 390×216pt
/// canvas (iPhone 14-class portrait keyboard, 4 rows), keyGap/rowGap 6pt,
/// letters layer with period/comma ON (the shipped default).
struct QwertyTapReferenceLayout {

    static let iPhonePortrait = QwertyTapReferenceLayout()

    private let frames: [Character: CGRect]

    init(bounds: CGRect = CGRect(x: 0, y: 0, width: 390, height: 216),
         keyGap: CGFloat = 6,
         rowGap: CGFloat = 6) {
        let rows = QwertyLayout.rows(layer: .letters, options: QwertyLayoutOptions())
        let layout = QwertyLayoutGeometry.layout(bounds: bounds,
                                                 rows: rows,
                                                 mode: .automatic,
                                                 idiom: .phone,
                                                 keyGap: keyGap,
                                                 rowGap: rowGap)
        var frames: [Character: CGRect] = [:]
        for (rowIndex, row) in rows.enumerated() {
            let rowFrames = layout.rows[rowIndex].frames
            for (keyIndex, key) in row.keys.enumerated() where keyIndex < rowFrames.count {
                if case .character(let base, _) = key.kind,
                   base.count == 1, let character = base.first, character.isLetter {
                    frames[Character(base.lowercased())] = rowFrames[keyIndex]
                }
            }
        }
        self.frames = frames
    }

    /// Frame of `character`'s key, or nil for characters not on the letters
    /// layer (apostrophes, digits). Case-insensitive.
    func frame(of character: Character) -> CGRect? {
        guard let lowered = character.lowercased().first else { return nil }
        return frames[lowered]
    }

    /// The injection shape `QwertyTapLikelihood` expects.
    func keyGeometry(of character: Character) -> (center: CGPoint, width: CGFloat)? {
        guard let frame = frame(of: character) else { return nil }
        return (center: CGPoint(x: frame.midX, y: frame.midY), width: frame.width)
    }

    /// All letters the layout knows — a sanity hook for tests.
    var letterCount: Int { frames.count }
}

// MARK: - Generator

enum QwertyTapCorpusGenerator {

    /// One corpus triple: what the user meant, what the decoder saw as a
    /// string, and where the taps physically landed.
    struct Sample {
        let intended: String
        let typed: String
        let taps: [CGPoint]
    }

    struct Config {
        /// Noise spread s for tap generation — deliberately 0.5, NOT the
        /// scorer's 0.45 default, so the model never scores its own exact
        /// generating distribution.
        var sigmaBase = 0.5
        /// Global offset prior: population taps skew ~2px down-right of key
        /// centers (Henze, "100,000,000 Taps", MobileHCI 2011).
        var globalOffset = CGVector(dx: 2.0, dy: 2.0)
        /// Per-tap outlier probability in parts per thousand (2%): a stray
        /// touch far off the key, testing robustness of the alignment.
        var outlierPerMille = 20
        /// Outlier displacement magnitude, in key widths (uniform in range).
        var outlierMagnitudeRange = 0.9...1.5
        /// For adjacent-key substitution taps: fraction of the way from the
        /// INTENDED key center toward the TYPED key center (>0.5 = past the
        /// boundary, so hit-testing yields the typed letter, but likelihood
        /// mass remains toward the intended key).
        var adjacentBiasTowardTyped = 0.65
        /// Noise multiplier for the biased adjacent-substitution taps (reduced
        /// so the between-keys placement stays the dominant signal).
        var adjacentTapNoiseScale = 0.35
        var seed: UInt64 = 20_260_815

        static let standard = Config()
    }

    /// Deterministic generation: same (pairs, layout, config) → identical
    /// samples. Pairs whose TYPED string contains a character with no key on
    /// the reference letters layer (apostrophes etc.) are skipped — there is
    /// no honest tap to fabricate for them. To keep every pair's draw count
    /// independent of config branches, all random draws for a tap are made
    /// unconditionally before deciding how to use them.
    static func samples(pairs: [QwertyEvalCorpus.Pair],
                        layout: QwertyTapReferenceLayout = .iPhonePortrait,
                        config: Config = .standard) -> [Sample] {
        var rng = TapSplitMix64(seed: config.seed)
        var samples: [Sample] = []
        samples.reserveCapacity(pairs.count)

        for pair in pairs {
            let typedCharacters = Array(pair.typed)
            let intendedCharacters = Array(pair.intended)
            let geometries = typedCharacters.map { layout.keyGeometry(of: $0) }
            guard !typedCharacters.isEmpty,
                  geometries.allSatisfy({ $0 != nil }) else { continue }

            let sameLength = typedCharacters.count == intendedCharacters.count
            var taps: [CGPoint] = []
            taps.reserveCapacity(typedCharacters.count)

            for (index, geometry) in geometries.enumerated() {
                guard let geometry = geometry else { continue }
                // Unconditional draws — keeps the RNG stream aligned across
                // branch decisions (determinism robustness, not correctness).
                let noiseX = rng.nextGaussian()
                let noiseY = rng.nextGaussian()
                let outlierRoll = rng.below(1000)
                let outlierMagnitude = rng.nextUnitUniform()
                let outlierAngle = rng.nextUnitUniform() * 2.0 * Double.pi

                // σ from the SAME anisotropic model the scorer uses,
                // including the first/last widening.
                let sigmaXMultiplier: Double
                if index == typedCharacters.count - 1 {
                    sigmaXMultiplier = QwertyTapLikelihood.lastTapSigmaXMultiplier
                } else if index == 0 {
                    sigmaXMultiplier = QwertyTapLikelihood.firstTapSigmaXMultiplier
                } else {
                    sigmaXMultiplier = 1.0
                }
                let width = Double(geometry.width)
                let sigmaX = config.sigmaBase * width
                    * QwertyTapLikelihood.sigmaXAnisotropy * sigmaXMultiplier
                let sigmaY = config.sigmaBase * width
                    * QwertyTapLikelihood.sigmaYAnisotropy

                let typedCharacter = typedCharacters[index]
                let intendedCharacter = sameLength ? intendedCharacters[index] : typedCharacter
                let isAdjacentSubstitution = sameLength
                    && typedCharacter != intendedCharacter
                    && QwertyKeyGeometry.areAdjacent(typedCharacter, intendedCharacter)
                    && layout.keyGeometry(of: intendedCharacter) != nil

                var tap: CGPoint
                if isAdjacentSubstitution,
                   let intendedGeometry = layout.keyGeometry(of: intendedCharacter) {
                    // THE SIGNAL: place the tap between the two keys, biased
                    // toward the typed one, with damped noise.
                    let bias = config.adjacentBiasTowardTyped
                    let baseX = Double(intendedGeometry.center.x)
                        + bias * Double(geometry.center.x - intendedGeometry.center.x)
                    let baseY = Double(intendedGeometry.center.y)
                        + bias * Double(geometry.center.y - intendedGeometry.center.y)
                    tap = CGPoint(
                        x: baseX + noiseX * sigmaX * config.adjacentTapNoiseScale,
                        y: baseY + noiseY * sigmaY * config.adjacentTapNoiseScale)
                } else {
                    tap = CGPoint(x: Double(geometry.center.x) + noiseX * sigmaX,
                                  y: Double(geometry.center.y) + noiseY * sigmaY)
                    if outlierRoll < config.outlierPerMille {
                        let range = config.outlierMagnitudeRange
                        let magnitude = (range.lowerBound
                            + outlierMagnitude * (range.upperBound - range.lowerBound)) * width
                        tap.x += CGFloat(magnitude * cos(outlierAngle))
                        tap.y += CGFloat(magnitude * sin(outlierAngle))
                    }
                }
                tap.x += config.globalOffset.dx
                tap.y += config.globalOffset.dy
                taps.append(tap)
            }
            samples.append(Sample(intended: pair.intended, typed: pair.typed, taps: taps))
        }
        return samples
    }

    // MARK: - Per-run cache

    /// One standard-config generation per process (the harness calls this from
    /// several tests/sweeps). No file fixture: determinism comes from the seed,
    /// so caching is a wall-clock optimization only.
    private static var standardCache: (pairCount: Int, samples: [Sample])?

    static func cachedStandardSamples(pairs: [QwertyEvalCorpus.Pair]) -> [Sample] {
        if let cache = standardCache, cache.pairCount == pairs.count {
            return cache.samples
        }
        let generated = samples(pairs: pairs)
        standardCache = (pairCount: pairs.count, samples: generated)
        return generated
    }
}

// MARK: - Seeded PRNG

/// SplitMix64 (Steele/Lea/Flood), implemented inline for the test target —
/// same rationale as `QwertyEvalCorpus.SplitMix64`: Foundation/stdlib RNGs are
/// not seedable, and stdlib sampling algorithms are not pinned across Swift
/// versions, so all draws go through `next()`-derived arithmetic only.
/// Extended with a Box-Muller Gaussian for tap noise.
struct TapSplitMix64 {

    private var state: UInt64

    init(seed: UInt64) {
        self.state = seed
    }

    mutating func next() -> UInt64 {
        state &+= 0x9E3779B97F4A7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58476D1CE4E5B9
        z = (z ^ (z >> 27)) &* 0x94D049BB133111EB
        return z ^ (z >> 31)
    }

    /// Uniform draw in 0..<bound (modulo bias irrelevant at corpus scale).
    mutating func below(_ bound: Int) -> Int {
        precondition(bound > 0, "below(_:) needs a positive bound")
        return Int(next() % UInt64(bound))
    }

    /// Uniform Double in [0, 1) — top 53 bits of one draw.
    mutating func nextUnitUniform() -> Double {
        Double(next() >> 11) * 0x1.0p-53
    }

    /// Standard normal via Box-Muller (one variate per call; the cosine leg
    /// only, so the draw count per tap stays fixed and auditable).
    mutating func nextGaussian() -> Double {
        let u1 = max(nextUnitUniform(), Double.leastNormalMagnitude)
        let u2 = nextUnitUniform()
        return (-2.0 * log(u1)).squareRoot() * cos(2.0 * Double.pi * u2)
    }
}
