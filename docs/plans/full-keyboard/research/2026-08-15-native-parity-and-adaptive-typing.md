# Native-Parity Typing & Adaptive Improvement — Research and Roadmap

**Date:** 2026-08-15
**Status:** Research complete, roadmap proposed, no decisions taken
**Prompt:** "The NumPad QWERTY keyboard has a bad type experience compared to native. Research deeply how we can match the type experience and make it improve over time as the user continues to use the keyboard."
**Inputs:** full current-state code audit; native-keyboard/competitor technique research; per-user adaptation literature. Sources cited inline; full list in §8.

---

## 1. Executive summary

The typing-v2 effort optimized the wrong layer first. The correction pipeline is now measured, gated, and near the ceiling of what string-based reranking can do (82.0% wiki top-1, eval-baseline doc) — yet the owner's on-device verdict was "pretty awful." That gap is explained by three things this research surfaced:

1. **Touch mechanics are not native-like.** The QWERTY page uses stock `UIButton` semantics: no multitouch rollover (second thumb down before first lifts is ignored), no slide-to-retarget, insertion on `touchUpInside` only. Native supports all three; every fast two-thumb typist hits this within the first sentence as dropped/misordered characters. No autocorrect engine can fix input events that were never delivered.
2. **The decoder never sees the user's actual taps.** Correction operates on the typed *string*; tap coordinates are captured (for offset personalization) and then thrown away. Native's core mechanism since the first iPhone is geometric: score candidate words by the likelihood of the recorded tap constellation (Kocienda's "pattern skew"; LatinIME/Gboard's Gaussian spatial model fused with an LM in a beam search). The failed Task-2 "spatial rerank" was string-edit-distance over key geometry — not tap likelihood — which is why it measured net-negative. This distinction is the single biggest quality lever left.
3. **Autocorrect defaults OFF.** Native ships correction on. Whatever we ship must be trustworthy enough to default on, or parity is definitionally unreachable.

"Improves over time" is buildable on infrastructure that already exists (touch-offset personalization, personal dictionary, TypingQualityCounters), upgraded with the production patterns from Gboard's published personalization papers: per-key Gaussian sufficient statistics with hierarchical backoff, committed-text ground-truth filtering, a decaying user n-gram cache interpolated into ranking, and per-user autocorrect-aggressiveness adaptation driven by the accept/revert counters we already collect.

One legal red flag found: the glide plan assumes clearance after Cerence US 7,706,616 expires 2026-12-21, but **US 7,750,891 (Tegic/Swype motion-parameter tracking) is active until 2028-03-20** and was asserted by Cerence against Apple in Sept 2025. Counsel must review it before glide ever goes light. Details §6.

Proposed order: **P0 touch mechanics → P1 tap-likelihood decoding → P2 adaptation → P3 prediction (deferred)**. P0 and P1 close the gap to native; P2 makes it widen in our favor over time.

### Relationship to prior research

This doc builds on, and in two places supersedes, `research/2026-07-10-priority-dictionaries-and-key-accuracy.md` (whose Phases A–C shipped) and `research/2026-07-21-eval-baseline.md`. Explicit deltas so the docs don't read as contradicting each other:

- **Restated, not new:** frequency-lexicon rerank, personal unigram learning, per-key mean-offset personalization, double-letter variants — all recommended there, all shipped; this doc takes them as the baseline.
- **Superseded by measurement:** the 2026-07-10 doc recommended keyboard-geometry-weighted edit distance as a "reasonable v1.5 candidate." It was built (Task 2 / `QwertySpatialScore`) and measured **net-negative** on both corpora (eval-baseline). §2.2 explains why — string-space adjacency is not tap likelihood — and P1 is the corrected version of that idea: same goal, but scoring against the *recorded tap coordinates* the string-space approach never saw. This is the one place this doc reverses a prior recommendation, and it does so on the eval evidence, not on new taste.
- **Upgraded with parameters that weren't yet public knowledge here:** the 2026-07-10 doc deferred "full Gaussian covariance personalization" as a vague v2+ item. §5.1 replaces that with the concrete production recipe (sufficient statistics, ~800-tap ring buffer, ≥50 samples/key backoff, committed-text ground truth, covariance explicitly *not* worth it per Gboard's own ablation) — a smaller lift than the July doc assumed.
- **Consistent:** the July doc recommended against literal hit-region resizing (Apple US 8,232,973); this doc keeps that position and adds the continuation-chain detail (§6).
- **Genuinely new here:** the touch-mechanics gap (§2.1 — multitouch rollover, slide-to-retarget; the glide research noted UIButton owns the touch lifecycle but only as "why swipes get eaten," never as a tap-typing quality gap); tap-likelihood decoding (P1); cache-LM personalization, aggressiveness adaptation, hierarchical backoff (§5.2–5.3); **US 7,750,891** (§6 — not in the oss-swipe-options patent catalogue, which cleared glide on 7,706,616 alone); and the app-group **write** restriction without Full Access (§5.4 — technical-feasibility covers Full Access for haptics/network but not container writes).

---

## 2. Diagnosis: why it types worse than native

### 2.1 Input mechanics (the part autocorrect can't repair)

| Behavior | Native | NumPad QWERTY today |
|---|---|---|
| Multitouch rollover (2nd finger down before 1st up) | Yes — two-thumb typing depends on it | No — glide recognizer ignores concurrent touches; buttons are stock `UIButton` |
| Slide finger to adjacent key, release there | Types the released key | Touch slides off → `touchUpOutside` → nothing typed |
| Commit timing | Touch-up for letters, touch-down for backspace/shift | Touch-up everywhere (backspace repeat exists) |
| LM-aware tap targeting | Everywhere, invisibly (anchored) | Only in inter-key gaps, capped ×0.3 |
| Key preview popup | Touch-down, extends above key | Present (in-bounds, iPhone only) ✓ |
| Slide from "123"/shift to key, release | Types and restores layer | No |
| Haptics/click | System setting | Full Access-gated (platform limit — correct) |

The canonical third-party implementation of native touch semantics is a single container view owning all touches with a touch→key map, retargeting on `touchesMoved`, handling each touch independently (archagon's ForwardingView pattern, BSD-licensed). Our manual-frame layout and pure `QwertyLayout` geometry make this a drop-in replacement at the view layer — `QwertyTouchRouting`'s zero-dead-zone logic already does the hard part of hit resolution and stays.

Latency looks healthy by construction (manual frames, no Auto Layout in the grid, lazy glide decoder) — Gboard's production bar is visible feedback ≤20ms and perception research puts the tap JND at ~64ms average. Worth measuring once (Instruments, tap→CATransaction commit) then guarding in the test protocol, not optimizing blind.

### 2.2 Decoding (where the remaining accuracy lives)

The eval baseline already told us the story, read with fresh eyes:

- "UITextChecker's own probability order already encodes a better prior than our spatial-cost resort" — because the resort had no tap data. String-space keyboard-adjacency is a weak proxy for the tap constellation.
- Part of the headroom is "a rank-1-vs-rank-3 problem, addressable by reranking" — exactly what a per-tap Gaussian likelihood term fixes: it distinguishes *which* adjacent-key error the user actually made, per tap, instead of treating all adjacency as equal cost.
- 21.3% of wiki misses are outside the 50k lexicon — lexicon growth + personal dictionary territory, no decoder fixes those.

What the production systems do (all published): score = Σ per-tap log P(touch|key) + log P(word). LatinIME's shipped constants: Gaussian over normalized key distance, σ floor 0.37, anisotropic (X weight 1.1, Y 0.95; first/last taps of a word wider), per-key upward-shifted "sweet spot" centers, log-space fusion with word frequency in a trie beam search. Gunawardana et al. (IUI 2010) adds the critical guardrail we should treat as policy: **anchoring** — a direct hit inside a key's core region is never overridden. That is the formal version of our existing "a wrong correction is worse than a missed one."

We do not need LatinIME's full trie beam search to capture most of this. Minimal version: keep `UITextChecker` + variants as the candidate generator, add recorded tap points as a scoring channel — for each candidate within edit-window of the typed word, alignment-score its letters against the tap sequence under the Gaussian model, blend with the existing frequency rerank. That is a rerank, so it slots into the current pipeline shape, the eval harness can measure it (needs tap-coordinate corpora, §7), and it is patent-clean (§6: probabilistic decoding, not hit-region resizing; prior art Goodman 2002).

### 2.3 Defaults and trust

`qwertyAutocorrect` defaults false. The confidence gate (len≥3, ED==1, checker head, rank≤5000, margin≥5) was tuned to make auto-apply safe enough to exist, not good enough to default on. The path to default-ON is: P1 decoder lifts top-1 materially → re-run precision/coverage harness → flip default under an RC kill switch, keeping the one-backspace revert as the escape hatch. Native parity is unreachable with correction opt-in; this should be an explicit goal, not a hope.

---

## 3. What "match native" means concretely

Beyond §2.1's table, the parity checklist items native users will subconsciously test, with current status:

- Double-space period ✓ (window 0.75s vs native's unpublished — parity-tune on device)
- Shift: one-shot, double-tap caps lock ✓, autocap-never-drops-user-shift ✓; **slide-from-shift one-shot capital ✗** (comes free with P0 touch routing)
- Backspace tiers ✓ (0.35s/0.10s/0.06s/word@2.5s — protocol should compare against native by feel)
- Space-bar cursor ✓ (0.35s hold); native blanks keycaps in trackpad mode — cosmetic gap
- Long-press alternates ✓; smart punctuation ✓; suggestion bar 3-slot with quoted literal ✓
- Correction UX: native (iOS 17+) underlines the corrected word with tap-to-revert; we have chip-undo + one-backspace revert. Adequate; underline-style affordance worth a later look (`insertText` gives us no attributed styling — would be a suggestion-bar treatment)
- Next-word prediction at empty prefix: native has it, we measured our bigram attempt at 2.2% hit@1 and correctly killed it. Stays out until P3 gates pass (§5.4)

Also verified platform limits worth restating so parity goals stay honest: no drawing above the keyboard's top edge (popups stay in-bounds), secure/phone fields never reach us, haptics/`playInputClick` need Full Access, and `documentContextBeforeInput` is sentence-scale — native's sentence-level retro-correction is partially out of reach on principle.

---

## 4. Roadmap

Ordered by (impact on perceived typing quality) ÷ (effort × risk). Each phase keeps the pre-registered-gate discipline from typing-v2.

### P0 — Native touch mechanics (highest impact, no ML, ~1–2 weeks)

Replace per-key `UIButton` event handling with a single touch-routing container over the existing view/geometry stack:

- Independent per-touch tracking → **multitouch rollover** (each touch owns its key; commit on that touch's up)
- `touchesMoved` retarget with popup following the finger → **slide-to-retarget**, slide-from-shift/123
- Existing `QwertyTouchRouting` (edge-distance, gap bias, personalization offsets) becomes the routing oracle for every touch event, not just gap hits
- Keep: touch-down popup, backspace/shift touch-down semantics, glide recognizer layering (glide upgrades from letter-key origins; tap routing is the recognizer's fail path — must retest the fail-fast thresholds)

Gate: the 7 `QwertyRealisticTypingTests` stay green; new UI tests for rollover (two overlapping touches → both letters, correct order) and slide-retarget; manual protocol Part B extended with a two-thumb burst script. Risk: touch-handling regressions on iPad split/floating — the geometry already models `splitGap`, reuse `hitRegions`.

### P1 — Tap-likelihood scoring channel (~2–3 weeks incl. corpus work)

- Record per-word tap sequences (already captured at touch-down for personalization; extend the envelope to hold the current word's points — transient, in-memory, cleared at boundary; nothing new persisted)
- Gaussian per-tap likelihood: σ ≈ 0.4–0.6 × key width (start at LatinIME's 0.37 floor, X>Y anisotropy), centers = geometry centers + personalization offsets (P2 upgrades these)
- Score candidates from the existing generator (checker guesses + variants + personal dictionary) by aligned tap likelihood; blend log-spatial + log-frequency into `rankCandidates`; **anchored**: typed-word-is-valid and direct-core-hit taps never lose to the blend (existing policy, now formalized)
- Extend the confidence gate to use spatial margin (top-1 vs top-2 spatial gap) as an additional auto-apply signal — this is what unlocks default-ON

Gates (pre-registered, same shape as §C): +5pp top-1 on the tap-coordinate corpus vs the shipped rerank; ≤2ms p95 added per boundary; zero regression on typos_wiki string corpus; memory delta ≈ 0. Corpus: §7. If it fails, we keep the harness and stop — same discipline as Tasks 7–8.

### P2 — Adaptation: "improves the longer you type" (~2–3 weeks, mostly upgrades of existing systems)

Detailed design in §5. Summary: per-key Gaussian sufficient statistics with hierarchical backoff replacing the current single-mean offsets; committed-text ground truth; decaying user n-gram cache interpolated into ranking; aggressiveness auto-tuning from the accept/revert counters. Each independently gated and RC-kill-switchable.

### P3 — Next-word prediction (deferred, unchanged gates)

The §C gates stand (+15pp over floor, ≤15MB, ≤16ms p95, zero GPL). What's changed since July: nothing in our measurements — but the competitive calibration is now concrete: Gboard's production next-word LM is a 1-layer LSTM, 6.4M params, 30k vocab (single-digit MB quantized); Apple's is a 34M-param transformer that needs ANE. A 6–8M-param quantized LSTM trained on public corpora is the first candidate that could plausibly clear the gates, and it is a real ML project, not a harness arm. Revisit after P0–P2 ship and only if the pack-strip prediction slot has product pull. iOS 26 Foundation Models framework is not extension-viable at our memory ceiling.

### Continuous — glide

Already built, dark, correctly gated. Legal action item in §6 **blocks** the assumed post-December enablement.

---

## 5. The adaptation system

Design goal: every hour of typing makes *this user's* keyboard measurably better, entirely on-device, deletable in one tap, and never worse than the global baseline. The literature's consensus architecture is hierarchical backoff — specific models activate only above sample thresholds, global prior remains a permanent fallback — and that shape appears in every subsection below.

### 5.1 Touch model v2 (upgrades `QwertyTouchPersonalization`)

Current: per-key decaying mean offset, smoothing 0.2, warmup 5 samples, acceptance-proxy filtering. Gboard's shipped system (arXiv 2209.11311) and Google's hierarchical SBM (CHI 2013) suggest four upgrades:

1. **Sufficient statistics, not smoothed means**: per key store (n, Σdx, Σdy) — optionally Σdx², Σdy² later; Gboard measured full covariance as not worth it (isotropic σ scaling sufficed). Kilobytes total.
2. **Ring-buffer retention as the forgetting mechanism**: keep the most recent ~800 accepted tap records in ~4 coarse buckets, expire whole buckets. Gboard found uniform weighting beat arithmetic decay. This also bounds what's on disk to something that cannot reconstruct typed text (privacy posture identical to today's).
3. **Hierarchical activation**: geometry prior (0 samples) → key-cluster offsets (~7 clusters, active early) → per-key Gaussians at **≥50 samples/key** (SBM's threshold). Below threshold, back off. This makes day-1 sane and week-4 personal.
4. **Stricter ground truth**: current filter drops samples on backspace/correction/chip. Adopt Gboard's rule outright — train only on taps from words committed via tap typing whose letters **survive in the final committed text**. Requires holding the word's tap batch until the *next* boundary confirms no edit. Closes the residual feedback loop where an accepted-but-wrong word trains the model.

Context-keying (device/layout-mode envelope) already exists and matches the literature's posture concern. Full posture inference (one-thumb vs two-thumb have *opposing* horizontal biases — ContextType, 89.7% accuracy from tap size + inter-tap timing) is a plausible v3; the envelope split by layout mode captures the iPad cases already.

These statistics feed both routing (P0) and the P1 decoder's Gaussian centers — one model, two consumers.

### 5.2 Lexicon and language-model personalization

Already have: personal dictionary (cap 1500, 3-acceptance protection, halving decay, session rejects) — this is a solid UserHistory dictionary and stays. UILexicon supplement ✓.

Add a **decaying cache LM** (Kuhn & De Mori 1990; exponential-decay variant Clarkson & Robinson 1997 — 35-year-old prior art, patent-safe): unigram + bigram counts over the user's committed words, exponential decay, interpolated into candidate ranking and (P3, if ever) prediction. Two concrete effects: the user's own frequent words win rank-1 fights against globally-more-frequent competitors (the rank-1-vs-3 problem, personalized), and suggestion-bar completions start reflecting *their* vocabulary. Storage: counts table in the app group, a few hundred KB cap with decay-driven eviction. Never sync'd, never logged, wiped by the existing Reset Typing Personalization — same privacy contract as the personal dictionary, documented in the same place.

Learned-word hygiene (all present or cheap): session-reject on revert ✓; per-word removal — add long-press-to-forget on suggestion chips; blocklist a correction after the user reverts it twice (native and Gboard both do a version of this).

### 5.3 Adaptive autocorrect aggressiveness

The counters in `TypingQualityCounters` (correctionsApplied, correctionReverts, suggestionsAccepted, backspaceTaps, shortAbandonedSessions) are exactly the per-user signals the literature says to condition on — currently used only for fleet analytics. Add a small on-device controller:

- **Revert-rate high** (user keeps undoing us) → tighten: raise the frequency-rank cap and margin, or drop to suggest-only. **Accept-rate high, revert-rate ~0** → relax toward native-level confidence (widen ED window to some ED-2 cases with strong spatial margin).
- **Typing-speed/precision conditioning** (Weir et al. CHI 2014 principle): fast bursts with high spatial confidence per tap → trust the literal more; slow deliberate typing on an unknown word is a "leave me alone" signal — we encode a version of this already via the personally-known guard.
- Bounded: aggressiveness moves within a pre-registered [floor, ceiling]; never auto-applies on fields with `autocorrectionType == .no`, URL/email keyboard types (check what `QwertyPageHost` does today — if not, this is a P0-adjacent fix).

This is the cheapest "it gets better with use" feature in the whole plan — the data collection already ships.

### 5.4 Learning plumbing and the Full Access caveat

**Verified sandbox rule** (Apple docs + practitioner consensus): without Full Access, a keyboard extension can **read** the shared app-group container but **not write** it. Our personalization currently writes `UserDefaults.group` from the extension. `RequestsOpenAccess = true` means users *can* grant it, but core typing must work without (App Review 4.4.1, and our own product plan). Action items:

1. **Empirically test today's persistence with Full Access OFF** on current iOS. If writes fail silently, personalization has been quietly dead for non-Full-Access users — which would also partially explain "pretty awful" on a fresh install.
2. Architecture that works either way: extension accumulates in its **own** sandbox container (always writable); with Full Access it additionally mirrors to the app group so the container app can run heavier consolidation (decay sweeps, cache-LM compaction, corpus-free retraining of cluster offsets) via `BGProcessingTask` (requiresExternalPower) and publish compact read-only artifacts back — the extension can always *read* those. Without Full Access, the extension does lightweight self-consolidation at page-exit (the flush point that already exists).
3. Policy note: App Review 4.4.1 explicitly permits collecting user activity "to enhance the functionality of the user's keyboard extension on the iOS device" — on-device learning is the sanctioned category. Keep the existing hard rules: no keystroke content in analytics, no sync, no export; aggregates and sufficient statistics only; one-tap reset already exists.

### 5.5 Anti-goals

No federated anything; no CoreML `MLUpdateTask` (wrong tool — count-based sufficient statistics dominate at this scale); no server round-trips; no learning in secure-adjacent contexts (card-number pattern suppression worth adding as belt-and-braces); no unbounded growth (every store above has a cap and an eviction rule).

---

## 6. Legal and policy findings

- **NEW / blocking for glide:** [US 7,750,891](https://patents.google.com/patent/US7750891) (Tegic/Swype, "selective input via motion-parameter tracking") is **active until 2028-03-20** and is among the patents Cerence asserted against Apple's QuickPath in *Cerence v. Apple* (W.D. Tex., filed Sept 2025). The oss-swipe-options doc's clearance analysis centers on US 7,706,616 (expires 2026-12-21, confirmed). The rest of the SHARK/Swype family is now expired (7,251,367 Jan-2025; 7,453,439 Feb-2025; 8,712,755 Oct-2025; 9,256,580 Feb-2026). **Counsel must evaluate 7,750,891 against `QwertyGlideCapture`/`QwertyGlideDecoder` before any glide enablement — the December date alone does not clear it.** Cerence's active litigation posture raises the stakes.
- **Apple's dynamic hit-target family** ([US 8,232,973](https://patents.google.com/patent/US8232973B2/en) + continuations through US 11,474,695) is alive to ~2031 and claims *resizing key hit regions* based on typed sequence. Practical enforcement against third-party keyboards: none observed in a decade of SwiftKey/Gboard/Fleksy shipping equivalents. Design-around adopted in this plan anyway: P1 does **probabilistic scoring of candidates** (prior art: Goodman et al. 2002, Himberg et al. 2003), never literal hit-region resizing; P0's routing bias remains the existing capped gap-resolution mechanism.
- **App Review:** 4.4.1 verbatim supports the P2 design (§5.4). Privacy nutrition label unchanged: nothing leaves the device.
- **Licenses:** everything proposed is implementable from Apache-2.0 (LatinIME constants/algorithms), BSD (ForwardingView pattern), MIT (SymSpell — already evaluated and rejected on merits), and published papers. GPL references (OpenBoard/HeliBoard) are read-only inspiration; KeyboardKit is now proprietary-licensed; Fleksy SDK requires Full Access — all three stay out.

---

## 7. Measurement plan

Extends the existing harness/protocol rather than replacing anything.

- **Tap-coordinate corpus** (new, needed for P1): synthesize from typos_wiki pairs by sampling tap points per intended letter from the LatinIME-parameter Gaussian (σ 0.37–0.6, anisotropic, offset priors from Henze's population data), producing (intended word, tap sequence, typed string) triples; plus a small real capture set — instrumented debug builds, self-typed, ~500 words across 3 devices/postures. Synthetic validates the math; real validates the synthesis.
- **Existing string corpora stay** as regression floors (typos_en, typos_wiki, KSR sentences); the §C gate culture (pre-registered thresholds, harness-first, wire only on pass) applies to every phase above.
- **On-device KPIs** from TypingQualityCounters, now with a per-user adaptive loop consuming them (§5.3) and fleet-level before/after via the existing `typing_quality` event: corrections-applied↑ with reverts↓ is the autocorrect-trust curve; backspaceRepeatSessions and shortAbandonedSessions are the "rage signals"; suggestion accept-rate is the bar's utility.
- **New UI tests** (P0): rollover ordering, slide-retarget, slide-from-shift; **protocol Part B** additions: two-thumb burst, walking one-thumb test.
- **Latency guard**: one-time Instruments measurement of tap→glyph and boundary-correction cost; then a p95 assertion in the harness (≤16ms/keystroke budget stands).
- **Adaptation efficacy** (P2): A/B within-user across time — error/revert rates in weeks 1 vs 3 with personalization on vs frozen (RC switch), on the fleet counters. Expected effect sizes are honest-small (Gboard shipped 0.05–1.9% words-modified improvement fleet-wide); the qualitative target is the owner's device verdict.

## 8. Primary sources

Native/decoder: Kocienda *Creative Selection* (pattern-skew accounts); [Gunawardana et al., IUI 2010 (anchored key-target resizing)](https://dl.acm.org/doi/pdf/10.1145/1719970.1719986); [LatinIME ProximityInfo + proximity_info_params.cpp (Apache-2.0, all spatial constants)](https://android.googlesource.com/platform/packages/inputmethods/LatinIME/+/master/java/src/com/android/inputmethod/keyboard/ProximityInfo.java); [Gboard decoder overview (Google Research)](https://research.google/blog/the-machine-intelligence-behind-gboard/); [Gboard FST decoding, arXiv 1704.03987](https://arxiv.org/pdf/1704.03987); [Gboard neural decoder, arXiv 2410.15575](https://arxiv.org/html/2410.15575v1); [Apple transformer predictive model analysis (Jack Cook)](https://jackcook.com/2023/09/08/predictive-text.html); [ForwardingView, tasty-imitation-keyboard](https://github.com/archagon/tasty-imitation-keyboard/blob/master/Keyboard/ForwardingView.swift); [archagon's extension write-up](http://archagon.net/blog/2014/11/08/the-trials-and-tribulations-of-writing-a-3rd-party-ios-keyboard/).
Adaptation: [Gboard spatial personalization, arXiv 2209.11311](https://arxiv.org/pdf/2209.11311); [hierarchical spatial backoff, CHI 2013](https://static.googleusercontent.com/media/research.google.com/en//pubs/archive/41930.pdf); [ContextType, CHI 2013](https://3dvar.com/Goel2013ContextType.pdf); [WalkType, CHI 2012](https://dl.acm.org/doi/10.1145/2207676.2208662); [Henze, 100M Taps, MobileHCI 2011](https://nhenze.net/uploads/100000000-Taps-Analysis-and-Improvement-of-Touch-Performance-in-the-Large.pdf); [Weir et al., UIST 2012 (GP touch models, ~200-tap budget)](https://www.dcs.gla.ac.uk/~rod/publications/WeiRogMur12.pdf); [cache LMs (Kuhn & De Mori 1990 line)](https://en.wikipedia.org/wiki/Cache_language_model); [Goodman et al. 2002, LM for soft keyboards](https://www.microsoft.com/en-us/research/wp-content/uploads/2016/02/p194-goodman.pdf); [VelociTap, CHI 2015](https://www.keithv.com/pub/velocitap/velocitap.pdf).
Platform/policy: [Apple: Creating a custom keyboard](https://developer.apple.com/documentation/uikit/creating-a-custom-keyboard); [Configuring open access](https://developer.apple.com/documentation/uikit/configuring-open-access-for-a-custom-keyboard); [requestSupplementaryLexicon](https://developer.apple.com/documentation/uikit/uiinputviewcontroller/requestsupplementarylexicon(completion:)); [App Review Guidelines 4.4.1](https://developer.apple.com/app-store/review/guidelines/); [extension memory/sandbox constraints (practitioner)](https://dev.to/tbds_2dadf2b626f315902eae/the-three-hard-constraints-of-an-ios-keyboard-extension-46af); [app-group write restriction thread](https://developer.apple.com/forums/thread/728434); [Jota et al., CHI 2013 (latency perception)](https://www.tactuallabs.com/papers/howFastIsFastEnoughCHI13.pdf).
Patents: [US 7,706,616](https://patents.google.com/patent/US7706616); [US 7,750,891](https://patents.google.com/patent/US7750891); [US 8,232,973](https://patents.google.com/patent/US8232973B2/en); [Cerence v. Apple coverage](https://9to5mac.com/2025/09/04/apple-hit-with-patent-lawsuit-over-hey-siri-and-virtual-keyboard-features/).

Unverified items carried from research (flagged, need empirical checks): native rollover commit timing; native backspace tier timings; haptics-requires-Full-Access (community consensus, no Apple statement); modern-device native keyboard metrics; app-group write behavior per iOS version (test §5.4-1).
