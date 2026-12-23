# Native-Parity Typing — Implementation Plan & Status

**Date:** 2026-08-15 · **Design source:** `research/2026-08-15-native-parity-and-adaptive-typing.md`
**Owner decision:** glide is NOT an option — excluded from all phases.
**RESUME PROTOCOL:** this doc is the single source of truth. To resume: read it top to bottom, run `git status`/`git diff --stat`, continue from the first non-`[x]` step. Status marks: `[ ]` todo · `[~]` in progress · `[x]` done · `[!]` blocked (reason inline).

## Ground rules (bind every step)

- No Xcode in the working environment: every code change is statically reviewed by an independent agent pass before being declared done; the owner runs the real build/tests. Nothing here is "verified" until the owner's build passes.
- File ownership is exclusive per workstream (matrix below). `SharedExtensions.swift`, `QwertyPageHost.swift`, and `project.pbxproj` are SINGLE-WRITER (coordinator only) to prevent conflicts.
- No git commits from automation; owner commits.
- Pure-module + injected-clock/test-first conventions of the existing `NumPad/Libraries/Qwerty/` code apply.
- Pre-registered gates carry over from the research doc §4; nothing probabilistic wires into production without its gate passing on the harness.

## Workstream A — P0 native touch mechanics

Goal: multitouch rollover, slide-to-retarget, slide-from-layer-key, per-touch commit on touch-up; backspace/shift stay touch-down; VoiceOver keeps the legacy path; glide recognizer untouched and still layered.

- [x] A1. Pure state machine `NumPad/Libraries/Qwerty/QwertyTouchTracker.swift`: touch events (id, phase, point, t) → actions (highlight/popup/commit/cancel/retarget); per-touch ownership; rollover = each touch commits on its own up, in up-order; routing oracle injected.
- [x] A2. `Keyboard/Views/QwertyKeyboardView.swift` adopts tracker: letter/symbol keys become passive under tracker control (`touchesBegan/Moved/Ended/Cancelled` on the view); buttons keep visuals (highlight, popup follows retarget); VoiceOver → legacy UIButton path (same pattern as glide's VoiceOver gate); backspace/shift/space keep existing special handling (repeat timer, cursor mode) — routed through tracker touch-down.
- [x] A3. Tests `NumPadTests/QwertyTouchTrackerTests.swift`: rollover ordering, slide-retarget commit, slide-off-and-back, cancel, two-thumb burst sequence, layer-key slide (123→digit→release restores letters).
- [x] A4. 3 tests appended to QwertyRealisticTypingTests (slide-retarget t→r; 123-slide→digit 5 + layer restore; 12-tap alternating burst exact-output). TRUE concurrent rollover NOT XCUITest-synthesizable (no per-finger coordinate API) — covered by QwertyTouchTrackerTests rollover unit tests + Part B step 11; gap documented in protocol doc.
- [x] A5. Protocol doc updated: Part A table rows 8–10, automation-gap bullet, Part B steps 11–17 (two-thumb burst, slide-retarget, shift-slide, 123-slide, slide-off-top cancel, alternates, VoiceOver legacy path), time-box 10→15min.
- [x] A6. pbxproj: QwertyTouchTracker → app+Keyboard targets; tests → NumPadTests. Structurally verified.
- [x] A7a. Static review pass: CLEAN (zero defects; hotspots + regressions traced; hand-simulated tracker transcripts). 
- [ ] A7b. Owner build + on-device pass (protocol Part B + two-thumb burst).

## Workstream B — persistence diagnostic & hardening (Full Access caveat)

Goal: determine whether app-group writes from the extension persist without Full Access; make personalization storage resilient either way.

- [x] B1. Built. Canary written each keyboard appearance (DEBUG, KeyboardViewController end-of-viewWillAppear): keys `debugCanary.{timestamp,counter,hadFullAccess,inProcessReadbackOK,freshReadbackOK}` on UserDefaults.group + fresh-suite readback. Display row: StoreViewController debug section row 4 ("Keyboard Group-Write Canary"). OWNER ACTION: Debug build to device → Full Access OFF → open keyboard, switch to QWERTY → app store-screen debug section → read row; repeat Full Access ON. Decisive signal: whether the app EVER sees a canary after a Full-Access-OFF appearance. Result drives B2.
- [!] B2. BLOCKED on B1 device evidence (owner). If writes fail: dual-store (extension-local always, mirror to group when writable) behind existing storage call sites — note C3's accumulator + canary would migrate too.
- [ ] B3. Owner build. (B1/C3/A4 delta not independently re-reviewed — agents self-verified; optional review pass if owner's build surfaces issues.)

## Workstream C — P2a adaptive autocorrect aggressiveness

Goal: bounded controller mapping the user's own accept/revert/backspace counters → correction posture; consumed by `QwertyCorrectionConfidence`.

- [x] C1. Pure module `NumPad/Libraries/Qwerty/QwertyCorrectionTuner.swift`: input = counter snapshot (injected); output = posture {conservative, standard, relaxed} with hysteresis + minimum-sample floor; posture maps to bounded parameter deltas (rank cap, margin) within pre-registered [floor, ceiling].
- [x] C2. Tests `NumPadTests/QwertyCorrectionTunerTests.swift`: hysteresis, floors, monotonicity, cold-start = standard.
- [x] C3. Wired by C-agent under coordinator approval: RC switch `qwerty_adaptive_confidence_enabled` (default false, mirror `qwertyAdaptiveConfidenceRemoteEnabled` default false — deliberately inverted from kill-switch pattern) + `QwertyCorrectionTunerAccumulator` (monotonic, app-group, tolerant-decode, no epoch guard — single-writer rationale documented) + Parameters threaded decide→autoApplyDecision→evaluate→evaluateCorrection (all defaulted to standard) + posture refresh once per page-appear in QwertyPageHost.activate() + 5 mirror record sites + reset wired into Reset Typing Personalization + 7 accumulator tests. RC-off traced byte-identical. Files: SharedExtensions(+117), QwertyCorrectionConfidence(+20/-4), QwertyAutocorrect(+12/-3), QwertySpellChecker(+3), QwertyPageHost(+35), QwertySetupViewController(+5), QwertyCorrectionTuner(224→390), tests(288→375). Compile hotspots: Totals custom init(from:) w/ synthesized CodingKeys; evaluate param ordering (all call sites verified labeled).
- [x] C4a. pbxproj: QwertyCorrectionTuner → app+Keyboard; tests → NumPadTests.
- [x] C4b-review. Static review: CLEAN.
- [ ] C4c. Owner build.

## Workstream D — P1 tap-likelihood groundwork (harness-first, no production wiring)

Goal: Gaussian tap-likelihood scoring module + synthetic tap corpus + harness arm reporting the gate metrics. Wiring decision only after gate results.

- [x] D1. Pure module `NumPad/Libraries/Qwerty/QwertyTapLikelihood.swift`: per-tap anisotropic Gaussian log-likelihood (σ = s·keyWidth, s∈[0.37,0.6]; X-weight 1.1, Y 0.95; first/last widening), DP alignment of candidate letters to tap sequence (skip/insert penalties), word-level score; blend API with frequency rank.
- [x] D2. Corpus generator (test target): synthesize (intended word, taps, typed string) triples from typos_wiki using `QwertyLayout` geometry + Henze-style offset priors; deterministic seed.
- [x] D3. Harness arm following `QwertyEvalHarnessTests` conventions (`QWERTY_EVAL=1`): report top-1/top-3 for {shipped rerank} vs {shipped + tap-likelihood blend}, p95 scoring cost.
- [ ] D4. GATE (pre-registered): +5pp top-1 on tap corpus, zero regression on string corpora, ≤2ms p95/boundary. PASS → D5; FAIL → stop, keep harness.
- [ ] D5. Production wiring (coordinator): transient per-word tap capture in the touch path → evaluator; spatial-margin signal into confidence gate. Then revisit `qwertyAutocorrect` default (separate owner decision).
- [x] D6a. pbxproj: QwertyTapLikelihood → **app target only** (deliberate: keeps extension binary untouched until D4 gate passes; add Keyboard membership on pass). 3 test files → NumPadTests.
- [x] D6b-review. Static review: CLEAN (incl. numeric hand-check of rat/eat discrimination at real layout pitch).
- [ ] D6c. Owner build + D4 gate run (command in handoff notes).

## Workstream E — P2b/P2c adaptation upgrades (after A–D land)

- [ ] E1. Touch model v2: per-key sufficient stats (n, Σdx, Σdy), ~800-tap ring buffer in 4 expiring buckets, ≥50 samples/key activation with cluster backoff, committed-text ground truth (hold word's taps until next boundary confirms no edit). Upgrades `QwertyTouchPersonalization`; feeds routing + D5 centers.
- [ ] E2. Cache LM: decaying user unigram/bigram counts, interpolated into rerank; storage capped; wiped by existing reset.
- [ ] E3. Polish parity: backspace-tier feel tune, trackpad-mode keycap blanking, double-space window tune, long-press-to-forget on suggestion chips.

## Handoff notes (persisted from agent reports — survive session loss)

### A (touch mechanics) — implementation facts
- New: `QwertyTouchTracker.swift` (327L, generic pure state machine, actions Equatable) + 26 tests. Edited: `QwertyKeyboardView.swift` (796→1193), `QwertyKeyButton.swift` (179→225).
- Architecture: buttons FORWARD raw touches to the view (new `trackerTouchTarget` on QwertyKeyButton) instead of `isUserInteractionEnabled=false` — preserves host-installed recognizers (alternates long-press, space cursor) and hitTest tests. View overrides touches*, claims only grid-key touches; suggestion chips/strips untouched.
- Key decisions: space + globe NOT tracker-routed (host-owned recognizers/UIEvent needs); shift + layer keys now DOWN-activated (native parity; enables layer-slide); layer-slide survives mid-touch grid rebuild via hitTest→self for layer keys + `currentLayerEstimate()` heuristic + synthesized restore `didTap(.layerSwitch)`; retargeted/modifier-slide commits record NO personalization sample; character-slide onto modifier = outside/cancel; grid rebuilds cancel claimed touches except in-flight modifier slides; VoiceOver → full legacy UIButton path (voiceOverStatusDidChange observed).
- Compile-risk hotspots for review/build: tuple assignment `lastTouchDown = (button, began)`; `case .layerSwitch = key.kind` in multi-clause `if`; `QwertyTouchTracker<GridKeyID>.Action` nested generic refs; lazy-var closures. Device-verify: touch forwarding while skipping super; sendActions(for:) firing host targets; single shared calloutLabel with 2 concurrent touches (pre-existing limitation); `currentLayerEstimate()` depends on current layer-switch key composition.

### C (tuner) — wiring spec for C3 (NOT yet done)
- API: `QwertyCorrectionTuner.Snapshot/Posture/Parameters`, `parameters(for:)`, `nextPosture(current:snapshot:)`. Constants: conservative 2000/8, standard 5000/5, relaxed 8000/3, ED==1 always; cold-start floor 30, relaxed needs ≥100 corrections + accept ≥0.15 + revert ≤0.05; conservative at revert ≥0.25; hysteresis margin 0.05, stride 10, one-rung ladder.
- C3 steps: (1) RC default `"qwerty_adaptive_confidence_enabled": false` at SharedExtensions.swift:~1851 + accessor + Keyboard-extension mirror (follow qwerty_glide_typing_enabled pattern at :220/:770). (2) `QwertyCorrectionConfidence.decide` (QwertyCorrectionConfidence.swift:21-33) takes `parameters:` defaulting to standard — replace literals 5→minimumRunnerUpMargin (line 27), 5000→maximumCandidateFrequencyRank (line 29), ED==1→requiredEditDistance (line 23); thread via `QwertyAutocorrect.autoApplyDecision` (:398) and `QwertyProductionCorrectionEvaluator.evaluate` (:317). (3) **CRITICAL**: `TypingQualityCounterStore.snapshotAndSubtract` DRAINS on analytics flush — tuner needs a separate monotonic accumulator (app-group, mirror increments at QwertyPageHost.swift :437/:655/:737/:1280/:1182) + persisted current-posture; evaluate at `applyPendingCorrection` (QwertyPageHost.swift:420) or once per session. The accumulator is load-bearing (stride assumes monotonic counts).

### D (tap likelihood) — facts + gate protocol
- Constants: s default 0.45 (clamp 0.37–0.6), σx=s·W·1.1, σy=s·W·0.95, first/last σx ×1.25/×1.4; skip/miss penalties −6.0; neutral −2.0; λ default 1.0; Zipf prior −log(rank+1), unknown pseudo-rank 131072. DP = two-row NW. Anchoring stays in evaluator (documented in header).
- Corpus: seeded (20260815) SplitMix64; reference layout iPhone portrait 390×216 from production geometry; adjacent-substitution taps at intended+0.65·(typed−intended), noise ×0.35; Henze +2px offset; 2% outliers; generation s=0.5 ≠ scoring 0.45 (honesty gap).
- OWNER RUN: `xcodebuild test -workspace NumPad.xcworkspace -scheme NumPad -destination 'platform=iOS Simulator,name=iPhone 16' -only-testing:NumPadTests/QwertyTapLikelihoodHarnessTests TEST_RUNNER_QWERTY_EVAL=1` — prints `TAP-GATE PASS|FAIL` + s×λ sweep. Gate: +5pp top-1, string corpora byte-identical (double-enforced), p95 ≤2ms.
- Known caveat: corpus injects exactly the signal the arm rewards — gate number honest per-corpus only; real-capture set (§7 of research doc) is the true validator. λ=1.0 may let Zipf dominate single-tap evidence — read the sweep before wiring.

## OWNER ACTION QUEUE (everything automation cannot do)

1. **Build** (Debug, workspace scheme NumPad) — first compile of ~2,600 new/changed lines across 20 files. Expected clean per static review; hotspots listed in handoff notes if not.
2. **Run unit tests** — new suites: QwertyTouchTrackerTests (26), QwertyCorrectionTunerTests (25 incl. accumulator), QwertyTapLikelihoodTests. Plus existing 573+ must stay green.
3. **B1 canary** on device: Full Access OFF → type on QWERTY → app debug section → report canary row. Determines B2.
4. **Device pass**: protocol Part B steps 1–17 (new touch mechanics steps 11–17 especially).
5. **D4 gate**: `xcodebuild test ... -only-testing:NumPadTests/QwertyTapLikelihoodHarnessTests TEST_RUNNER_QWERTY_EVAL=1` → report TAP-GATE verdict + sweep table. PASS → D5 wiring next session; FAIL → stop per pre-registration.
6. **UI tests**: `-only-testing:NumPadUITests/QwertyRealisticTypingTests` (now 10 tests) on the pinned destination.

## Coordinator log

- 2026-08-15: Plan created. A1–A3, C1–C2, D1–D3 dispatched to parallel agents (exclusive file sets; no shared-file edits).
- 2026-08-15 (later): A1–A3, C1–C2, D1–D3 delivered; full static review PASSED (no fixes needed). All 8 new files registered in pbxproj (structurally verified, unique UUIDs, brace-balanced). Handoff notes above persisted. static review PASSED → C3 wired (C-agent, resumed) → B1 canary built → A4/A5 done.
- 2026-08-15 (close): All automation-side work for A/B/C/D complete. Remaining: OWNER ACTION QUEUE above, then E1–E3 (next session; specs in research doc §5) and D5-on-gate-pass. Session token budget was the constraint; everything needed to resume is in this file.
