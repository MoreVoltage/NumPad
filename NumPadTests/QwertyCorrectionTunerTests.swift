import XCTest
@testable import NumPad

final class QwertyCorrectionTunerTests: XCTestCase {

    private func snapshot(applied: Int,
                          reverts: Int = 0,
                          shown: Int = 0,
                          accepted: Int = 0,
                          taps: Int = 0) -> QwertyCorrectionTuner.Snapshot {
        QwertyCorrectionTuner.Snapshot(
            correctionsApplied: applied,
            correctionReverts: reverts,
            suggestionsShown: shown,
            suggestionsAccepted: accepted,
            keyTaps: taps)
    }

    // MARK: - Cold start / minimum-evidence floor

    func test_coldStartAlwaysStandardRegardlessOfCurrentPostureAndRates() {
        // 29 applied is below the 30-correction floor; even an extreme revert rate or a
        // perfect record must answer .standard from every starting posture.
        let awful = snapshot(applied: 29, reverts: 20)
        let pristine = snapshot(applied: 29, reverts: 0, shown: 100, accepted: 60)
        for current in QwertyCorrectionTuner.Posture.allCases {
            XCTAssertEqual(
                QwertyCorrectionTuner.nextPosture(current: current, snapshot: awful),
                .standard)
            XCTAssertEqual(
                QwertyCorrectionTuner.nextPosture(current: current, snapshot: pristine),
                .standard)
        }
    }

    func test_zeroCorrectionsIsStandardAndDividesSafely() {
        XCTAssertEqual(
            QwertyCorrectionTuner.nextPosture(current: .relaxed,
                                              snapshot: snapshot(applied: 0)),
            .standard)
    }

    func test_floorBoundary_thirtyCorrectionsIsEvaluated() {
        // Exactly 30 clears the floor and is a stride multiple, so a bad rate acts on it.
        XCTAssertEqual(
            QwertyCorrectionTuner.nextPosture(current: .standard,
                                              snapshot: snapshot(applied: 30, reverts: 9)),
            .conservative)
    }

    // MARK: - Stride gate

    func test_offStrideSnapshotsHoldCurrentPosture() {
        // 95 applied clears the floor but is not a multiple of 10: even a 40% revert rate
        // must not move the posture until the next multiple.
        let hot = snapshot(applied: 95, reverts: 38)
        XCTAssertEqual(
            QwertyCorrectionTuner.nextPosture(current: .standard, snapshot: hot),
            .standard)
        XCTAssertEqual(
            QwertyCorrectionTuner.nextPosture(current: .relaxed, snapshot: hot),
            .relaxed)
        // On the multiple, the same signal transitions.
        XCTAssertEqual(
            QwertyCorrectionTuner.nextPosture(current: .standard,
                                              snapshot: snapshot(applied: 100, reverts: 40)),
            .conservative)
    }

    // MARK: - Conservative entry and hysteresis exit

    func test_highRevertRateEntersConservative() {
        XCTAssertEqual(
            QwertyCorrectionTuner.nextPosture(current: .standard,
                                              snapshot: snapshot(applied: 100, reverts: 30)),
            .conservative)
    }

    func test_conservativeEntryBoundary() {
        // Exactly 0.25 enters; just below does not.
        XCTAssertEqual(
            QwertyCorrectionTuner.nextPosture(current: .standard,
                                              snapshot: snapshot(applied: 100, reverts: 25)),
            .conservative)
        XCTAssertEqual(
            QwertyCorrectionTuner.nextPosture(current: .standard,
                                              snapshot: snapshot(applied: 100, reverts: 24)),
            .standard)
    }

    func test_conservativeExitRequiresClearingEntryThresholdByMargin() {
        // Inside the hysteresis band [0.20, 0.25) the posture holds.
        XCTAssertEqual(
            QwertyCorrectionTuner.nextPosture(current: .conservative,
                                              snapshot: snapshot(applied: 200, reverts: 44)),
            .conservative) // 0.22
        XCTAssertEqual(
            QwertyCorrectionTuner.nextPosture(current: .conservative,
                                              snapshot: snapshot(applied: 200, reverts: 40)),
            .conservative) // exactly 0.20: not yet cleared by the margin
        XCTAssertEqual(
            QwertyCorrectionTuner.nextPosture(current: .conservative,
                                              snapshot: snapshot(applied: 200, reverts: 38)),
            .standard) // 0.19: cleared
    }

    // MARK: - Relaxed entry (all three conditions) and hysteresis exit

    func test_relaxedRequiresLowRevertsHighVolumeAndAccepts() {
        let qualifying = snapshot(applied: 200, reverts: 8, shown: 200, accepted: 40)
        XCTAssertEqual(
            QwertyCorrectionTuner.nextPosture(current: .standard, snapshot: qualifying),
            .relaxed)

        // Volume below 100: same clean rates, no relax.
        XCTAssertEqual(
            QwertyCorrectionTuner.nextPosture(
                current: .standard,
                snapshot: snapshot(applied: 90, reverts: 3, shown: 90, accepted: 20)),
            .standard)

        // Accept rate below 0.15: user ignores the bar, no relax.
        XCTAssertEqual(
            QwertyCorrectionTuner.nextPosture(
                current: .standard,
                snapshot: snapshot(applied: 200, reverts: 8, shown: 200, accepted: 10)),
            .standard)

        // Revert rate above 0.05: no relax.
        XCTAssertEqual(
            QwertyCorrectionTuner.nextPosture(
                current: .standard,
                snapshot: snapshot(applied: 200, reverts: 14, shown: 200, accepted: 40)),
            .standard)
    }

    func test_relaxedEntryBoundaries() {
        // Exactly revert 0.05, volume 100, accept 0.15 all qualify (inclusive thresholds).
        XCTAssertEqual(
            QwertyCorrectionTuner.nextPosture(
                current: .standard,
                snapshot: snapshot(applied: 100, reverts: 5, shown: 100, accepted: 15)),
            .relaxed)
    }

    func test_noSuggestionsShownNeverRelaxes() {
        // Accept rate is defined as 0 when nothing was shown.
        XCTAssertEqual(
            QwertyCorrectionTuner.nextPosture(
                current: .standard,
                snapshot: snapshot(applied: 200, reverts: 0, shown: 0, accepted: 0)),
            .standard)
    }

    func test_relaxedExitRequiresClearingMargin() {
        // Revert rate exactly 0.10 (entry 0.05 + margin 0.05) still holds relaxed.
        XCTAssertEqual(
            QwertyCorrectionTuner.nextPosture(
                current: .relaxed,
                snapshot: snapshot(applied: 200, reverts: 20, shown: 200, accepted: 40)),
            .relaxed)
        // 0.11 clears the band: back to standard.
        XCTAssertEqual(
            QwertyCorrectionTuner.nextPosture(
                current: .relaxed,
                snapshot: snapshot(applied: 200, reverts: 22, shown: 200, accepted: 40)),
            .standard)
        // Accept rate exactly 0.10 (entry 0.15 − margin 0.05) still holds relaxed.
        XCTAssertEqual(
            QwertyCorrectionTuner.nextPosture(
                current: .relaxed,
                snapshot: snapshot(applied: 200, reverts: 6, shown: 200, accepted: 20)),
            .relaxed)
        // Accept 0.09 clears the band: back to standard.
        XCTAssertEqual(
            QwertyCorrectionTuner.nextPosture(
                current: .relaxed,
                snapshot: snapshot(applied: 200, reverts: 6, shown: 200, accepted: 18)),
            .standard)
    }

    // MARK: - Ladder: one rung per evaluation

    func test_relaxedNeverJumpsStraightToConservative() {
        let storm = snapshot(applied: 100, reverts: 30, shown: 100, accepted: 20)
        let first = QwertyCorrectionTuner.nextPosture(current: .relaxed, snapshot: storm)
        XCTAssertEqual(first, .standard)
        // The next stride multiple with the same signal completes the descent.
        XCTAssertEqual(
            QwertyCorrectionTuner.nextPosture(
                current: first,
                snapshot: snapshot(applied: 110, reverts: 33, shown: 110, accepted: 20)),
            .conservative)
    }

    func test_conservativeNeverJumpsStraightToRelaxed() {
        let pristine = snapshot(applied: 200, reverts: 0, shown: 200, accepted: 60)
        XCTAssertEqual(
            QwertyCorrectionTuner.nextPosture(current: .conservative, snapshot: pristine),
            .standard)
    }

    // MARK: - No flapping across a slow threshold crossing

    func test_slowRevertRampProducesExactlyOneTransition() {
        // Revert rate climbs slowly from 0.20 to 0.28 across eleven stride multiples.
        // Exactly one transition (standard → conservative at the 0.25 crossing) may occur,
        // and the posture must never bounce back while the rate stays above the exit band.
        let stream: [(applied: Int, reverts: Int)] = [
            (100, 20), (110, 23), (120, 26), (130, 30), (140, 33), (150, 36),
            (160, 40),  // 0.25 — the crossing
            (170, 44), (180, 48), (190, 52), (200, 56)
        ]
        var posture = QwertyCorrectionTuner.Posture.standard
        var transitions = 0
        for point in stream {
            let next = QwertyCorrectionTuner.nextPosture(
                current: posture,
                snapshot: snapshot(applied: point.applied, reverts: point.reverts))
            if next != posture { transitions += 1 }
            posture = next
        }
        XCTAssertEqual(transitions, 1)
        XCTAssertEqual(posture, .conservative)
    }

    func test_nextPostureIsDeterministic() {
        let sample = snapshot(applied: 120, reverts: 30, shown: 50, accepted: 10, taps: 900)
        let first = QwertyCorrectionTuner.nextPosture(current: .standard, snapshot: sample)
        let second = QwertyCorrectionTuner.nextPosture(current: .standard, snapshot: sample)
        XCTAssertEqual(first, second)
    }

    // MARK: - Parameters mapping

    func test_parametersMapping() {
        XCTAssertEqual(
            QwertyCorrectionTuner.parameters(for: .conservative),
            QwertyCorrectionTuner.Parameters(
                maximumCandidateFrequencyRank: 2000,
                minimumRunnerUpMargin: 8,
                requiredEditDistance: 1))
        XCTAssertEqual(
            QwertyCorrectionTuner.parameters(for: .standard),
            QwertyCorrectionTuner.Parameters(
                maximumCandidateFrequencyRank: 5000,
                minimumRunnerUpMargin: 5,
                requiredEditDistance: 1))
        XCTAssertEqual(
            QwertyCorrectionTuner.parameters(for: .relaxed),
            QwertyCorrectionTuner.Parameters(
                maximumCandidateFrequencyRank: 8000,
                minimumRunnerUpMargin: 3,
                requiredEditDistance: 1))
    }

    func test_standardParametersMatchShippedConfidenceGate() {
        // The permanent fallback must equal the literals in QwertyCorrectionConfidence.decide
        // (rank cap 5000, runner-up margin 5) until that function consumes Parameters.
        let standard = QwertyCorrectionTuner.parameters(for: .standard)
        XCTAssertEqual(standard.maximumCandidateFrequencyRank, 5000)
        XCTAssertEqual(standard.minimumRunnerUpMargin, 5)
    }

    func test_editDistanceNeverVariesByPostureAndCeilingHolds() {
        for posture in QwertyCorrectionTuner.Posture.allCases {
            let parameters = QwertyCorrectionTuner.parameters(for: posture)
            XCTAssertEqual(parameters.requiredEditDistance, 1,
                           "ED widening is out of scope until tap-likelihood lands")
            XCTAssertLessThanOrEqual(parameters.maximumCandidateFrequencyRank, 8000,
                                     "no posture may exceed the registered rank ceiling")
            XCTAssertGreaterThanOrEqual(parameters.minimumRunnerUpMargin, 3,
                                        "no posture may drop below the registered margin floor")
        }
        // Postures order strictly: tighter rank cap pairs with wider margin.
        let conservative = QwertyCorrectionTuner.parameters(for: .conservative)
        let standard = QwertyCorrectionTuner.parameters(for: .standard)
        let relaxed = QwertyCorrectionTuner.parameters(for: .relaxed)
        XCTAssertLessThan(conservative.maximumCandidateFrequencyRank,
                          standard.maximumCandidateFrequencyRank)
        XCTAssertLessThan(standard.maximumCandidateFrequencyRank,
                          relaxed.maximumCandidateFrequencyRank)
        XCTAssertGreaterThan(conservative.minimumRunnerUpMargin,
                             standard.minimumRunnerUpMargin)
        XCTAssertGreaterThan(standard.minimumRunnerUpMargin,
                             relaxed.minimumRunnerUpMargin)
    }
}

/// Storage-free core of the accumulator only. The UserPrefs-facing facade (record /
/// currentSnapshot / persistedPosture / reset) reads the real `UserDefaults.group` suite —
/// the same live suite `QwertyPersonalDictionaryTests` touches directly — so it is
/// deliberately NOT exercised here: no injection seam exists and polluting the shared app
/// group from unit tests is not worth adding one for four one-line pass-throughs.
final class QwertyCorrectionTunerAccumulatorTests: XCTestCase {

    func test_emptyAndGarbageDataDecodeAsColdStart() {
        XCTAssertEqual(QwertyCorrectionTunerAccumulator.totals(from: Data()),
                       QwertyCorrectionTunerAccumulator.Totals())
        XCTAssertEqual(
            QwertyCorrectionTunerAccumulator.totals(from: Data("not json".utf8)),
            QwertyCorrectionTunerAccumulator.Totals())
    }

    func test_encodeDecodeRoundtrip() {
        let totals = QwertyCorrectionTunerAccumulator.Totals(
            correctionsApplied: 120, correctionReverts: 7,
            suggestionsShown: 300, suggestionsAccepted: 55, keyTaps: 9000)
        let data = QwertyCorrectionTunerAccumulator.data(from: totals)
        XCTAssertFalse(data.isEmpty)
        XCTAssertEqual(QwertyCorrectionTunerAccumulator.totals(from: data), totals)
    }

    func test_missingKeysDecodeAsZero() {
        // A blob written by an older build with fewer fields must not throw away the state.
        let partial = Data(#"{"correctionsApplied": 42}"#.utf8)
        let totals = QwertyCorrectionTunerAccumulator.totals(from: partial)
        XCTAssertEqual(totals.correctionsApplied, 42)
        XCTAssertEqual(totals.correctionReverts, 0)
        XCTAssertEqual(totals.suggestionsShown, 0)
        XCTAssertEqual(totals.suggestionsAccepted, 0)
        XCTAssertEqual(totals.keyTaps, 0)
    }

    func test_negativeValuesClampToZero() {
        // The totals are monotonic by construction; a negative can only mean corruption and
        // must clamp so the tuner's rate math stays well defined.
        let corrupt = Data(#"{"correctionsApplied": -5, "correctionReverts": 3}"#.utf8)
        let totals = QwertyCorrectionTunerAccumulator.totals(from: corrupt)
        XCTAssertEqual(totals.correctionsApplied, 0)
        XCTAssertEqual(totals.correctionReverts, 3)
    }

    func test_applyingMirrorsExactlyTheFiveTunerEvents() {
        var totals = QwertyCorrectionTunerAccumulator.Totals()
        for event in TypingQualityCounters.Event.allCases {
            totals = QwertyCorrectionTunerAccumulator.applying(event, to: totals)
        }
        // One pass over every event bumps each mirrored counter exactly once...
        XCTAssertEqual(totals, QwertyCorrectionTunerAccumulator.Totals(
            correctionsApplied: 1, correctionReverts: 1,
            suggestionsShown: 1, suggestionsAccepted: 1, keyTaps: 1))
        // ...and the analytics-only events are no-ops.
        let before = totals
        for event: TypingQualityCounters.Event in
            [.backspaceTaps, .backspaceRepeatSessions, .pageSwitches, .shortAbandonedSessions] {
            totals = QwertyCorrectionTunerAccumulator.applying(event, to: totals)
        }
        XCTAssertEqual(totals, before)
    }

    func test_snapshotMapping() {
        let totals = QwertyCorrectionTunerAccumulator.Totals(
            correctionsApplied: 100, correctionReverts: 25,
            suggestionsShown: 40, suggestionsAccepted: 6, keyTaps: 800)
        let snapshot = totals.snapshot
        XCTAssertEqual(snapshot, QwertyCorrectionTuner.Snapshot(
            correctionsApplied: 100, correctionReverts: 25,
            suggestionsShown: 40, suggestionsAccepted: 6, keyTaps: 800))
        // And the mapped snapshot drives the tuner as expected (0.25 revert rate).
        XCTAssertEqual(
            QwertyCorrectionTuner.nextPosture(current: .standard, snapshot: snapshot),
            .conservative)
    }

    func test_postureTokenRoundtripAndUnknownFallsBackToStandard() {
        for posture in QwertyCorrectionTuner.Posture.allCases {
            let token = QwertyCorrectionTunerAccumulator.storedValue(of: posture)
            XCTAssertEqual(QwertyCorrectionTunerAccumulator.posture(fromStored: token), posture)
        }
        XCTAssertEqual(QwertyCorrectionTunerAccumulator.posture(fromStored: ""), .standard)
        XCTAssertEqual(QwertyCorrectionTunerAccumulator.posture(fromStored: "aggressive"),
                       .standard)
    }
}
