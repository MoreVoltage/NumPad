import Foundation

/// Bounded adaptive controller that maps the user's own long-run typing-quality counters
/// (`TypingQualityCounters`) to a correction *posture* — a pre-registered, hand-audited set
/// of confidence-gate deltas for `QwertyCorrectionConfidence`. This is deliberately not a
/// learned model: every reachable parameter combination is a named constant below, so the
/// worst possible outcome of a bad signal is one of three postures we already reviewed.
///
/// Pure type by contract: no UIKit, no storage reads, no clocks. The caller constructs a
/// `Snapshot` from whatever counter source it owns and injects it; `nextPosture` is a pure,
/// deterministic function of `(current, snapshot)` so it can be characterized exhaustively
/// in unit tests and replayed against logged counter streams. The one storage boundary lives
/// in `QwertyCorrectionTunerAccumulator` at the bottom of this file — everything above it
/// stays storage-free.
///
/// Scope guard: edit distance stays `== 1` in ALL postures. Widening the edit-distance gate
/// is explicitly out of scope until the tap-likelihood work lands — a rank/margin change
/// only re-weighs candidates the checker already believes in, while an ED change admits a
/// whole new candidate population we have no precision evidence for.
enum QwertyCorrectionTuner {

    // MARK: - Inputs

    /// Point-in-time view of the long-run counters this controller consumes. All values are
    /// cumulative since the last counter reset (they only grow), which is what makes the
    /// stride-based re-evaluation in `nextPosture` well defined. The caller — never this
    /// module — is responsible for reading them out of `TypingQualityCounterStore`.
    struct Snapshot: Equatable {
        /// Auto-applied corrections (`TypingQualityCounters.Event.correctionsApplied`).
        let correctionsApplied: Int
        /// Backspace-immediately-after-correction reverts (`.correctionReverts`). Each one
        /// is the strongest negative signal we have: the user actively undid us.
        let correctionReverts: Int
        /// Candidate impressions in the suggestion bar (`.suggestionsShown`).
        let suggestionsShown: Int
        /// Suggestion-bar taps on a candidate (`.suggestionsAccepted`). A user who taps
        /// suggestions demonstrably wants help, which is a precondition for relaxing.
        let suggestionsAccepted: Int
        /// Raw key taps (`.keyTaps`). Carried for context/volume sanity by callers and
        /// future rules; the current decision rule does not read it.
        let keyTaps: Int

        /// Fraction of applied corrections the user reverted. Defined as 0 when no
        /// corrections were applied (the cold-start floor fires long before this matters).
        var revertRate: Double {
            guard correctionsApplied > 0 else { return 0 }
            return Double(correctionReverts) / Double(correctionsApplied)
        }

        /// Fraction of shown suggestions the user accepted. Defined as 0 when nothing was
        /// shown, so a user who never sees the bar can never qualify for `.relaxed`.
        var suggestionAcceptRate: Double {
            guard suggestionsShown > 0 else { return 0 }
            return Double(suggestionsAccepted) / Double(suggestionsShown)
        }
    }

    // MARK: - Outputs

    /// The three pre-registered gate configurations. `standard` is today's shipped gate and
    /// the permanent fallback: cold start, kill switch, or any unexpected signal lands here.
    enum Posture: Equatable, CaseIterable {
        /// Auto-apply is rarer: for users whose revert rate shows we correct too eagerly.
        case conservative
        /// Exactly the values shipped in `QwertyCorrectionConfidence.decide` today.
        case standard
        /// Auto-apply is slightly more willing: only for users with long, clean histories
        /// who demonstrably use suggestions. Never looser than the registered ceiling.
        case relaxed
    }

    /// Confidence-gate deltas for one posture, in the exact units
    /// `QwertyCorrectionConfidence.decide` uses. `Equatable` so tests can pin the mapping.
    struct Parameters: Equatable {
        /// Candidate must sit at or under this frequency rank to auto-apply
        /// (replaces the literal `5000` in `QwertyCorrectionConfidence.decide`).
        let maximumCandidateFrequencyRank: Int
        /// Runner-up must trail the winner by at least this many rank positions
        /// (replaces the literal `5` in `QwertyCorrectionConfidence.decide`).
        let minimumRunnerUpMargin: Int
        /// Always 1, in every posture — see the scope guard in the type doc comment.
        let requiredEditDistance: Int
    }

    // MARK: - Pre-registered parameter bounds

    /// Today's shipped gate (rank cap 5000, margin 5) — the permanent fallback. Must stay
    /// byte-for-byte equal to the literals in `QwertyCorrectionConfidence.decide` until that
    /// function consumes `Parameters` directly.
    static let standardParameters = Parameters(
        maximumCandidateFrequencyRank: 5000,
        minimumRunnerUpMargin: 5,
        requiredEditDistance: 1)

    /// Tightened gate: only very common candidates (rank ≤ 2000) with a decisive lead
    /// (margin ≥ 8) auto-apply. Chosen so a high-revert user keeps top-of-lexicon fixes
    /// ("teh" → "the") while everything marginal demotes to suggest-only.
    static let conservativeParameters = Parameters(
        maximumCandidateFrequencyRank: 2000,
        minimumRunnerUpMargin: 8,
        requiredEditDistance: 1)

    /// Loosened gate — and the registered ceiling: no posture may ever exceed rank cap 8000
    /// or drop the margin below 3, no matter what the counters say. Rank 8000 stays inside
    /// the frequency lexicon's well-attested head; margin 3 still rejects genuine ties.
    static let relaxedParameters = Parameters(
        maximumCandidateFrequencyRank: 8000,
        minimumRunnerUpMargin: 3,
        requiredEditDistance: 1)

    /// The gate deltas for a posture. Total function — every posture maps to one of the
    /// three pre-registered constants above; there is no interpolation between them.
    static func parameters(for posture: Posture) -> Parameters {
        switch posture {
        case .conservative: return conservativeParameters
        case .standard: return standardParameters
        case .relaxed: return relaxedParameters
        }
    }

    // MARK: - Decision-rule constants

    /// Minimum-evidence floor: below 30 applied corrections the revert rate is dominated by
    /// noise (a single revert swings it by >3 points), so the controller always answers
    /// `.standard` — the cold-start state and the state every counter reset returns us to.
    static let minimumCorrectionsForTuning = 30

    /// Entering `.relaxed` demands a longer clean history than merely leaving the floor:
    /// at 100+ applied corrections a ≤5% revert rate is a real pattern, not a lucky week.
    static let relaxedMinimumCorrections = 100

    /// Revert rate at or above which we enter `.conservative`. One in four corrections
    /// undone means the gate is clearly miscalibrated for this user's vocabulary.
    static let conservativeEntryRevertRate = 0.25

    /// Revert rate at or below which `.relaxed` becomes reachable (with the volume and
    /// accept-rate preconditions): one undo in twenty corrections or fewer.
    static let relaxedEntryRevertRate = 0.05

    /// Suggestion accept rate required to enter `.relaxed`. A user who taps at least ~1 in 7
    /// shown candidates demonstrably wants correction help; relaxing for a user who ignores
    /// the bar entirely would be loosening on absence of evidence.
    static let relaxedEntryAcceptRate = 0.15

    /// Hysteresis width: to *leave* a posture, the signal must clear the entry threshold's
    /// opposite side by this much (leave `.conservative` only below 0.25 − 0.05 = 0.20;
    /// leave `.relaxed` only above 0.05 + 0.05 = 0.10 or below accept 0.15 − 0.05 = 0.10).
    /// Without this band, a rate hovering at a threshold would flap every evaluation.
    static let hysteresisMargin = 0.05

    /// Re-evaluation stride: the posture is only reconsidered when `correctionsApplied` is
    /// a multiple of this value; between multiples `nextPosture` returns `current`
    /// unchanged. Combined with the hysteresis band this bounds transitions to at most one
    /// per 10 applied corrections, and cumulative counters make each multiple fire once.
    static let evaluationStride = 10

    // MARK: - Decision rule

    /// The posture to use from here on, given the posture in force and a counter snapshot.
    /// Pure and deterministic — equal inputs always produce equal outputs.
    ///
    /// Rule, in priority order:
    /// 1. Minimum-evidence floor: `< 30` corrections applied → `.standard`, always
    ///    (overrides current posture, stride, and every rate — this is also the safe state
    ///    a counter reset drops us back into).
    /// 2. Stride gate: `correctionsApplied` not a multiple of 10 → hold `current`.
    /// 3. Ladder step with hysteresis (at most one rung per evaluation, so a signal spike
    ///    can never jump `.relaxed` → `.conservative` in one step — it passes through
    ///    `.standard`, giving the next 10 corrections a chance to disconfirm):
    ///    - from `.standard`: revert rate ≥ 0.25 → `.conservative`;
    ///      revert rate ≤ 0.05 AND ≥ 100 corrections AND accept rate ≥ 0.15 → `.relaxed`;
    ///      otherwise stay `.standard`.
    ///    - from `.conservative`: stay until revert rate < 0.20 (entry 0.25 cleared by the
    ///      0.05 hysteresis margin), then step to `.standard`.
    ///    - from `.relaxed`: stay until revert rate > 0.10 or accept rate < 0.10 (each
    ///      entry threshold cleared by the margin on its opposite side), then step to
    ///      `.standard`.
    static func nextPosture(current: Posture, snapshot: Snapshot) -> Posture {
        // 1. Minimum-evidence floor — unconditional fallback to the shipped gate.
        guard snapshot.correctionsApplied >= minimumCorrectionsForTuning else {
            return .standard
        }

        // 2. Stride gate — cheap damper; between multiples nothing is reconsidered.
        guard snapshot.correctionsApplied % evaluationStride == 0 else {
            return current
        }

        let revertRate = snapshot.revertRate
        let acceptRate = snapshot.suggestionAcceptRate

        switch current {
        case .standard:
            // Entry thresholds apply exactly (≥ / ≤); the margin only guards exits.
            if revertRate >= conservativeEntryRevertRate {
                return .conservative
            }
            if revertRate <= relaxedEntryRevertRate,
               snapshot.correctionsApplied >= relaxedMinimumCorrections,
               acceptRate >= relaxedEntryAcceptRate {
                return .relaxed
            }
            return .standard

        case .conservative:
            // Leave only once the revert rate clears the entry threshold by the margin;
            // a rate lingering in [0.20, 0.25) keeps the tightened gate.
            if revertRate < conservativeEntryRevertRate - hysteresisMargin {
                return .standard
            }
            return .conservative

        case .relaxed:
            // Leave when either qualifying signal decays past its margin band. Volume
            // (`correctionsApplied`) is cumulative and can only grow, so it is an entry
            // precondition but never an exit trigger.
            if revertRate > relaxedEntryRevertRate + hysteresisMargin {
                return .standard
            }
            if acceptRate < relaxedEntryAcceptRate - hysteresisMargin {
                return .standard
            }
            return .relaxed
        }
    }
}

// MARK: - Monotonic accumulator (the storage boundary)

/// App-group-backed monotonic mirror of the tuner's input counters, plus the persisted
/// posture. `TypingQualityCounterStore` cannot feed the tuner directly: its totals are
/// DRAINED into one analytics event per app foreground (`snapshotAndSubtract`), so it never
/// retains the cumulative, only-growing history that `QwertyCorrectionTuner.nextPosture`'s
/// evidence floor and stride logic are defined over. This mirror only ever grows — until the
/// user clears it from the Reset Typing Personalization row, which restarts the tuner at the
/// cold-start floor (`.standard`).
///
/// Concurrency — deliberately NO `qwertyPersonalizationEpoch` guard: that odd/even seqlock
/// exists because the personalization stores are read-modify-written by the keyboard while
/// the app can reset them mid-transaction, making a stale write-back corrupting. Here the
/// keyboard extension is the ONLY writer (`record`/`persist(posture:)` below) and the app
/// only ever CLEARS both keys (`reset()`), so the worst possible race outcome is one lost
/// increment or one stale posture token — and a stale posture over freshly-zeroed counters is
/// immediately demoted to `.standard` by the <30-corrections evidence floor. Fail-safe by the
/// tuner's own rules, so the epoch machinery would buy nothing.
///
/// PRIVACY: five integers and one posture token; never typed text. Same rules as the other
/// QWERTY personalization keys — writes are never followed by `SettingsSync.post()`, never
/// analytics-read, and there is no export path.
///
/// The decode/apply/encode core below is storage-free and unit-tested; only the four
/// UserPrefs-facing conveniences at the bottom touch the app group.
enum QwertyCorrectionTunerAccumulator {

    /// The JSON-coded persisted shape. The Codable keys ARE the storage format — renaming a
    /// field is a data migration, not a refactor. A missing key (older blob after a future
    /// field addition) decodes as 0 via the decoding init below.
    struct Totals: Codable, Equatable {
        var correctionsApplied = 0
        var correctionReverts = 0
        var suggestionsShown = 0
        var suggestionsAccepted = 0
        var keyTaps = 0

        init(correctionsApplied: Int = 0,
             correctionReverts: Int = 0,
             suggestionsShown: Int = 0,
             suggestionsAccepted: Int = 0,
             keyTaps: Int = 0) {
            self.correctionsApplied = correctionsApplied
            self.correctionReverts = correctionReverts
            self.suggestionsShown = suggestionsShown
            self.suggestionsAccepted = suggestionsAccepted
            self.keyTaps = keyTaps
        }

        /// Tolerant decoding: each field is optional-with-default so a blob written by an
        /// older build (fewer fields) or a future one (more fields) never throws the whole
        /// state away. Negative values are clamped to 0 — the totals are monotonic by
        /// construction, so a negative can only mean a corrupted blob, and clamping keeps the
        /// tuner's rate math well defined.
        init(from decoder: Decoder) throws {
            let container = try decoder.container(keyedBy: CodingKeys.self)
            correctionsApplied = max(0, (try? container.decode(Int.self, forKey: .correctionsApplied)) ?? 0)
            correctionReverts = max(0, (try? container.decode(Int.self, forKey: .correctionReverts)) ?? 0)
            suggestionsShown = max(0, (try? container.decode(Int.self, forKey: .suggestionsShown)) ?? 0)
            suggestionsAccepted = max(0, (try? container.decode(Int.self, forKey: .suggestionsAccepted)) ?? 0)
            keyTaps = max(0, (try? container.decode(Int.self, forKey: .keyTaps)) ?? 0)
        }

        /// The tuner-facing view of these totals.
        var snapshot: QwertyCorrectionTuner.Snapshot {
            QwertyCorrectionTuner.Snapshot(
                correctionsApplied: correctionsApplied,
                correctionReverts: correctionReverts,
                suggestionsShown: suggestionsShown,
                suggestionsAccepted: suggestionsAccepted,
                keyTaps: keyTaps)
        }
    }

    // MARK: Pure core (storage-free)

    /// Decodes a persisted blob. Empty or undecodable data yields zeroed totals — the
    /// cold-start state — never an error: a corrupted blob must degrade to `.standard`
    /// behavior, not break typing.
    static func totals(from data: Data) -> Totals {
        guard !data.isEmpty,
              let decoded = try? JSONDecoder().decode(Totals.self, from: data) else {
            return Totals()
        }
        return decoded
    }

    /// Encodes totals for persistence. An encoding failure (practically impossible for five
    /// Ints) degrades to empty data, i.e. a clean cold start.
    static func data(from totals: Totals) -> Data {
        (try? JSONEncoder().encode(totals)) ?? Data()
    }

    /// One counter event folded into the totals. Only the five tuner inputs are mirrored;
    /// every other `TypingQualityCounters.Event` is a deliberate no-op (they are analytics
    /// signals, not tuner evidence).
    static func applying(_ event: TypingQualityCounters.Event, to totals: Totals) -> Totals {
        var next = totals
        switch event {
        case .correctionsApplied: next.correctionsApplied += 1
        case .correctionReverts: next.correctionReverts += 1
        case .suggestionsShown: next.suggestionsShown += 1
        case .suggestionsAccepted: next.suggestionsAccepted += 1
        case .keyTaps: next.keyTaps += 1
        case .backspaceTaps, .backspaceRepeatSessions, .pageSwitches, .shortAbandonedSessions:
            break
        }
        return next
    }

    /// Posture ⇄ stored-token mapping. Unknown or empty tokens decode as `.standard` — the
    /// permanent fallback — so a blob from a build with different postures can never select
    /// an unreviewed configuration.
    static func posture(fromStored raw: String) -> QwertyCorrectionTuner.Posture {
        switch raw {
        case "conservative": return .conservative
        case "relaxed": return .relaxed
        default: return .standard
        }
    }

    static func storedValue(of posture: QwertyCorrectionTuner.Posture) -> String {
        switch posture {
        case .conservative: return "conservative"
        case .standard: return "standard"
        case .relaxed: return "relaxed"
        }
    }

    // MARK: App-group facade (keyboard writes, app clears)

    /// Mirrors one counter event into the app group. No-op while the
    /// `qwerty_adaptive_confidence_enabled` switch is off (mirrored as
    /// `FeatureFlags.qwertyAdaptiveConfidenceRemoteEnabled`, default false), so the OFF state
    /// performs zero additional storage writes — byte-identical shipped behavior.
    static func record(_ event: TypingQualityCounters.Event) {
        guard FeatureFlags.qwertyAdaptiveConfidenceRemoteEnabled else { return }
        UserPrefs.qwertyTunerCountersData = data(
            from: applying(event, to: totals(from: UserPrefs.qwertyTunerCountersData)))
    }

    /// The tuner input as currently persisted.
    static func currentSnapshot() -> QwertyCorrectionTuner.Snapshot {
        totals(from: UserPrefs.qwertyTunerCountersData).snapshot
    }

    /// The posture in force, as last persisted (`.standard` on cold start / unknown token).
    static func persistedPosture() -> QwertyCorrectionTuner.Posture {
        posture(fromStored: UserPrefs.qwertyTunerPostureRaw)
    }

    static func persist(posture: QwertyCorrectionTuner.Posture) {
        UserPrefs.qwertyTunerPostureRaw = storedValue(of: posture)
    }

    /// App-side clear, invoked from the Reset Typing Personalization row alongside
    /// `QwertyTouchPersonalizationPersistence.resetAll()`. Restores the tuner to cold start:
    /// zero evidence ⇒ `.standard` posture by the evidence floor.
    static func reset() {
        UserPrefs.qwertyTunerCountersData = Data()
        UserPrefs.qwertyTunerPostureRaw = ""
    }
}
