# Onboarding 2.0 — "Spectacle, Zero-Fail" Plan

**Date:** 2026-07-16 (rev 3, 2026-07-17 — packs showcase replaces the free-pack claim)
**Status:** APPROVED — rev-3 mockups implemented on `feat/onboarding-2`
**Scope:** Container-app first-run onboarding + one product change it requires (the free-pack claim). Keyboard extension logic untouched except reading one new entitlement flag it already knows how to read. Builds on the existing WOW → ENABLE → TRY IT architecture (`OnboardingFlow`, `OnboardingViewController` + step children).

**Rev 2 changes (owner notes):**
1. Step 1 is a **congratulatory montage**, not a playable keyboard — the mock is non-interactive (users haven't agreed to/enabled the keyboard yet, and recreating interactive keyboard behavior in UI is expensive and unnecessary). Math is one scenario among several, not the headline.
2. Step 2 becomes **"Pick your free pack"** — every user chooses one paid pack to own free. New entitlement work package in §4.
3. **Keyboard accuracy everywhere:** every onboarding rendering of the keyboard is built from the real layout data (`Item.all(type:)` / `PackKeys.symbols(for:)`) so it can never drift. Plus a new **high-contrast pack row** user option.
4. Finish screen shows a **numpad**, not a QWERTY glyph.

**Rev 3 changes (owner decision 2026-07-17):**
1. The **free-pack claim is OUT** — the claim added a one-shot entitlement mechanism, and the finish build-up couldn't crown for skippers (stage 3 was skipped with no claim). **Math is the universal free pack.**
2. Step 2 becomes a **PACKS showcase**: a grid of the six pack cards, each tappable to a per-pack "in action" demo — a STATIC SCREEN (never a live keyboard rendering): 1-2 scenario scenes in the montage's visual language, the pack's real symbols as chips (from `PackKeys`; `DateTimeTokens` labels for Date & Time), a one-liner, and the price ("$1.99 · or included with Pro"), plus a quiet ⭐ Pro row on the grid. Detail state is an **in-place swap** ("Back to packs" returns); Continue always advances from either state. `OnboardingStep.freePack` → `.packs` (analytics value migrated to "packs"; the flow never shipped) and the conditional skip routing is gone — every step now shows unconditionally.
3. Finish build-up stage 3 **always crowns with the Math pack row** (single-sourced from `OnboardingMockLayout.build(pack: .math)`); the "You claimed X" ghost line is gone; the missions convert-variant now keys on real Units/Cooking **entitlement**, not the defunct claim.
4. The shipped free-pack entitlement core + Packs/Store claim surfaces are **SHELVED, not removed**: `free_pack_enabled` RC defaults **off** (dormant future promo lever); `FreePackTests` keep it honest.

---

## 1. Where we are

The shipped flow (fresh installs only, remote-kill-switchable, one-shot, skippable):

| Step | What it does today | What it lacks |
|---|---|---|
| WOW | Animated keyboard mock (live math + pack cycling), 5-word headline | Leads with math (not the app's priority focus); mock layout is hand-built and can drift from the real keyboard; no "you made a good purchase" moment for a paid app |
| ENABLE | Static 3-row instructions, Settings deep link, live enablement detection on foreground, confetti on success | No animated walkthrough; **no recovery path** when the user returns un-enabled; Full Access never explained |
| TRY IT | Bare text field + "try 25*4=" + a paragraph of long-press hints | No guidance, no completion feeling; hints are a wall of text nobody reads |

Handoff: `completion` → `ViewController.presentFirstRunUpsellIfNeeded` (un-personalized Pro pitch).

## 2. Design thesis

- **Spectacle** = the keyboard performing real, recognizable jobs (cards, spreadsheets, math) via choreographed button presses — plus exactly two earned celebration moments (enablement, mission completion). The mock **displays**; it never pretends to **be** the keyboard.
- **Zero-fail** = every step has a skip, every failure state has a named recovery, and the one genuinely hard step (iOS Settings) gets the full choreography budget.
- **Paid-app respect** = the user already paid. Step 1 congratulates the purchase; step 2 hands them real value (a free pack of their choosing) before we ask them to do anything.

Psychological spine: **Congratulate → Show the catalog (Math is already theirs) → Personalize → The One Hard Step → Guided first success → Earned upsell.**

Target: **under 90 seconds** from first launch to typing with their own themed keyboard.

### Mock-accuracy rule (applies to every step)

Any keyboard rendered during onboarding is generated from the same pure data the real keyboard uses — `Item.all(type:includeSwitchKey:returnKeyTitle:)` layout rows and `PackKeys.symbols(for:)` — i.e. pack row on top, then `1 2 3 | ,` / `4 5 6 | .` / `7 8 9 | space`, bottom row `pack-switch · globe · 0 · ⌫ · return` (slot keys honor `CustomKeys.slots`; reversed mode honored). `OnboardingKeyboardMockView` is refactored to consume `Item` rows instead of hand-coded keys, so onboarding visuals can never drift from the shipping keyboard. It renders key *presses* as choreography; it accepts no touches.

## 3. The new flow — six steps

```
WELCOME  →  FREE PACK  →  YOUR LOOK  →  ENABLE  →  MISSIONS  →  FINISH
 (~10s)       (~8s)         (~5s)     (30–45s)     (~30s)     (handoff)
```

### Step 1 — WELCOME (congratulatory montage; replaces WOW)

**Job:** congratulate the purchase, then prove it was smart — by showing the keyboard doing several real jobs.

- Headline: **"Great choice."** Sub: "You just gave every app a real number pad."
- **Scenario montage** — an auto-rotating loop (~4s each) of real contexts, each showing the accurate mock numpad *typing into that context* via animated button presses:
  1. 💳 **Card entry** — a card-number field fills as digit keys press (default numpad, no pack row — accurate for this context).
  2. 📊 **Spreadsheets** — a cell gets a figure; slot keys (comma/period) star.
  3. 🧮 **Quick math** — `25×4=` pressed out on the Math pack row, live result chip appears. Math is *in* the montage — shown off with button presses — it just doesn't lead it.
  4. 🧾 **Invoices & codes** — a total with currency symbols from the Finance row (also quietly previews packs before step 2).
- Scenario pips under the montage; user can tap a pip to jump (pips are the only interactive element — the keyboard itself never is).
- **Why non-interactive:** the user hasn't enabled (agreed to) the keyboard yet, so a playable replica both overpromises and front-runs consent; and recreating real key behavior in UI is cost without benefit. Choreographed presses deliver the spectacle at a fraction of the build.
- CTA: **"Get Started"**. Skip top-right. Progress dots: 5.

### Step 2 — FREE PACK (new; the "give" moment)

**Job:** real value delivery + self-identification + investment, one tap.

- Headline: **"Pick your free pack."** Sub: "Math & more are built in. One premium pack is on us — your choice."
- Six cards = the six paid packs: 💰 Finance · 🧪 Symbols & Science · 👨‍💻 Programmer · 📅 Date & Time · 📏 Units · 🍳 Cooking.
- **Instant payoff:** tapping a card morphs the mock's pack row to that pack's real symbols (Finance: `$ € £ ¥ ₹ ¢ % ‰ ( )`). CTA becomes **"Claim Finance — free"**; a quiet confirm line states the policy ("Yours to keep").
- Claiming also makes it the **active pack** (existing group-defaults write + `SettingsSync.post()`).
- "Decide later" ghost link — skippers can claim from the Packs/Store screens afterward (§4.2).
- Analytics: `free_pack_claimed {pack, source: onboarding}` — this event segments the funnel *and* the store attribution.

### Step 3 — YOUR LOOK (new)

**Job:** deepen investment; themes are NumPad's most visible delight and today users may never find them.

- **"Make it yours."** — 6–8 curated swatches; the mock keyboard **repaints live** with a soft spring. Premium themes badged and previewable ("included with Pro"), never a lock ambush. Free choice applies immediately.
- **NEW — high-contrast pack row toggle** on this screen: accent-tinted pack keys for users who want the pack row to pop (owner note: offer the styling the rev-1 mockups accidentally showed, as an *option*). Persisted as `UserPrefs.highContrastPackRow`; also surfaced as a standing setting (Home), keyboard reads it via the usual defaults+`SettingsSync` path. Small render change in the keyboard's `Cell`/`StackView` styling for pack-row items.
- Skippable; default theme pre-selected so "Continue" never requires a choice.

### Step 4 — ENABLE (the make-or-break — full choreography budget)

Unchanged from rev 1; summarized:

- **"One switch to flip."** Animated walkthrough loop (miniature Settings journey: *Keyboards → Add New Keyboard → NumPad*, tap indicator, ~6s loop; reduced-motion fallback = static rows).
- Primary CTA **"Open Settings"** (existing `URL.keyboard` deep link); quiet **"I'll do this later"** (Home's Instructions row remains the standing path).
- Live detection stays (foreground observer → `Keyboard.isKeyboardEnabled`) → confetti + success haptic + **"You're in!"** → auto-advance.
- **No-luck recovery ladder (new):** return un-enabled → headline "Almost — here's the exact path", numbered slowed steps, "Try again"; second failed return adds "Show me every step" → full `InstructionsViewController` content inline.
- **Full Access:** informational line only ("Bonus: flip Allow Full Access while you're there…"); the system dialog is never triggered during onboarding — deferred to the first contextual need (e.g. clipboard long-press).
- Already-enabled installs auto-skip (existing pure gate).

### Step 5 — MISSIONS (rebuild of TRY IT)

Unchanged from rev 1; summarized:

- **"Three tiny missions"** checklist over a real text field: ① Type `25×4=` — watch the answer appear ② Long-press `%` — tax & tip ③ Long-press `0` — clipboard history (swaps to `.`/snippets when Full Access is off; 📏/🍳 claimants get `=`/convert for ②).
- Tick = spring + light haptic; all three → **"You're a natural."** (celebration #2 of exactly 2). "Done" always visible.
- Detection is app-side only (text-field contents + delegate callbacks). The keyboard extension still never logs.
- This is the first time the user touches the *real* keyboard — with their claimed pack and chosen theme on it. The investment pays off here.

### Step 6 — FINISH (handoff, personalized)

- Full-screen moment built around a **three-stage numpad build-up** (owner spec, 2026-07-16):
  1. **Start** — the mini numpad as-is: the 3×3 digit grid + `0`.
  2. **Grow** — the remaining non-pack keys animate in **all at once**: the slot column (`, . space`) and the bottom row (`⊞ 🌐 ⌫ return`), with `0` gliding from its mini position into its bottom-row slot — completing the real default layout (same `Item.all()` data as every other mock).
  3. **Crown** — the claimed pack's row animates in on top (quick left-to-right cascade of its real `PackKeys` symbols). No claim → this stage is skipped and the layout stays default.
  - Reduced Motion: three crossfaded states, no movement. VoiceOver: announced as a single described animation.
- "You're a natural.", stats line ("Set up in 48 seconds · 3/3 missions").
- Existing `presentFirstRunUpsellIfNeeded` stays, now fed the claimed pack so the Pro pitch leads with *adjacent* value ("You claimed Finance — Pro adds the other five, premium themes, custom keyboard…"). Store attribution via existing `source=` pattern.

## 4. Free-pack entitlement — work package

The one real product change in this plan. Everything routes through `Monetization`'s existing single-source-of-truth helpers, so surface code changes are minimal.

### 4.1 Model & gating (pure logic, unit-tested first)

- New `Constants.freePackChoice` key; `Monetization.freePackID: String?` (`@UserDefault`, `.group`) storing a `KeyboardType` raw value.
- Pure helper `Monetization.isFreePack(_ pack:)`, folded into the existing gates — `isPackLocked`/`isLocked(pack:)`, `isKeyLocked(pack:row:)`, `isConversionOverlayReachable` + the category-entitlement helper. Because every lock chip, tap handler, and overlay already consults these, **all surfaces follow automatically**; the keyboard extension needs zero new code beyond the flag read it already does.
- Validation at the boundary: only the six claimable pack IDs accepted; anything else ignored (no way to "claim" Pro or a decode-only pack).

### 4.2 Claim UX

- **Onboarding step 2** is the primary claim surface (inline confirm before locking in).
- **Skippers:** a "Your free pack is waiting" row in `PacksViewController` + a banner in `StoreViewController` until claimed. Same confirm.
- **Already-entitled users:** grandfathered and Pro users never see claim UI (everything's already theirs — step 2 renders as a plain "what's your world?" pick for upsell personalization only). Individual pack owners can still claim a *different* pack.

### 4.3 Policy decision (owner — see §7)

| Option | Behavior | Risk |
|---|---|---|
| **A. Permanent one-shot (recommended)** | Confirmed once, never changes | Mis-taps — mitigated by explicit confirm step |
| B. Swappable with cooldown (e.g. 30 days) | Swap re-locks the old pack | Complexity; support questions |
| C. Freely swappable | One free slot, any pack | Serial-swapping erodes $1.99 SKUs |

### 4.4 Persistence & devices

- v1: device-local (app-group defaults). Reinstall loses the claim → user simply re-claims (it's free; no revenue exposure). Multi-device: claim per device, acceptable v1; Pro's iCloud sync can carry it later.
- Considered and rejected for v1: a $0 StoreKit product (real receipt, cross-device, Family-Sharing semantics) — App Store review friction and `StoreManager` churn outweigh the benefit; the local flag reuses everything that exists. Revisit if support tickets say otherwise.

### 4.5 Pricing interplay (flag for owner)

With one pack free per user, the effective à-la-carte ceiling drops from ~$11.94 to ~$9.95 vs. Pro at $11.99 — the "just under Pro" anchor widens to a ~$2 gap. Pro's extras (themes, custom keyboard, iCloud, Kiosk) may well carry that; flagging it so the pricing decision is deliberate, not accidental. Also decide: is the free claim **new-cohort only** or **everyone** (existing users get the Store banner too — goodwill play, RC-controllable)?

### 4.6 Safety & measurement

- RC kill switch `free_pack_enabled` (off → step 2 degrades to a pick-your-world step with no claim; Store banner hidden).
- Analytics: `free_pack_claimed {pack, source: onboarding|packs|store}`; funnel joins against `store_viewed`/purchase events to watch cannibalization vs. conversion lift.

## 5. Zero-fail matrix

| Failure mode | Catch |
|---|---|
| Skips at any step | Onboarding never re-traps; Home Instructions row + Store/Packs claim surfaces remain |
| Returns from Settings un-enabled | No-luck ladder: animation → numbered steps → full instructions inline |
| Never returns from Settings | One-shot flag consumed at presentation; next launch is the normal app |
| Keyboard already enabled (backup restore) | ENABLE auto-skips (existing pure gate) |
| Reduce Motion on | Montage becomes static scenario cards with a crossfade; static walkthrough rows; success = banner + haptic |
| VoiceOver | All controls labeled; montage announced as a demo animation with a text description per scenario |
| Existing user updating | Never sees onboarding (existing `isExistingUser` gate); may still get the free-pack Store banner per §4.5 decision |
| Remote kill needed | `onboarding_enabled` covers the flow; `free_pack_enabled` covers the claim independently |
| Claim mis-tap | Inline confirm before lock-in (policy A) |
| iPad | Two-column layout (copy left, mock right); floating-keyboard heuristic already handled extension-side |

## 6. Spectacle inventory (each with its reduced-motion fallback)

1. **Scenario montage** — choreographed key presses filling real contexts (cards → sheets → math-with-live-chip → invoices) on the accurate mock (fallback: static cards, crossfade).
2. **Pack-row morph** on free-pack selection (fallback: instant swap).
3. **Live theme repaint** + high-contrast toggle flip (fallback: instant repaint).
4. **Animated Settings walkthrough loop** (fallback: static rows) — *the* craft investment.
5. **Enablement celebration**: confetti + haptic + card flip (fallback: banner + haptic).
6. **Mission ticks** + the finish screen's three-stage numpad build-up: mini digits → full layout all-at-once → claimed pack row cascade (fallback: three crossfaded states).

Haptics via `UIImpactFeedbackGenerator` (app-side; no Full Access dependency in-app).

## 7. Open questions for the owner

1. **Free-pack policy:** permanent one-shot (recommended) vs. cooldown-swap vs. free-swap (§4.3)?
2. **Free-pack audience:** new installs only, or everyone including existing users via Store banner (§4.5)?
3. **Pricing anchor:** comfortable with the ~$9.95 à-la-carte residual vs. Pro $11.99 (§4.5)?
4. **Premium themes in step 3:** shown-and-badged (default) or free-only?
5. **Sound:** key-click on the montage's choreographed presses — tasteful or too much?
6. **QWERTY:** confirm the NumPad Type step slot (post-missions, at GA) stays out of scope for this build.

## 8. Implementation phases (after mockup sign-off)

Repo rules apply: TDD (pure logic first, `OnboardingFlow`-style), small files, immutable models, code review per phase. Each phase independently shippable behind `onboarding_enabled` / `free_pack_enabled`.

- **Phase 1 — Free-pack entitlement core.** §4.1 pure logic + tests; Store/Packs claim surfaces (§4.2); RC switch; analytics. *(Ships value even before the new onboarding does.)*
- **Phase 2 — Flow skeleton.** `OnboardingStep` 3→5; `FreePackViewController` + `LookViewController` (programmatic, matching existing step children); claim + theme writes; high-contrast pref plumbed (`UserPrefs` + keyboard `Cell`/`StackView` styling).
- **Phase 3 — Mock accuracy + montage.** `OnboardingKeyboardMockView` refactor to render from `Item.all()`/`PackKeys` (accuracy rule, §2); scenario montage choreography with reduced-motion fallback.
- **Phase 4 — ENABLE choreography.** `SettingsWalkthroughView` (animated loop + static variant); no-luck ladder as pure logic (`OnboardingEnableStep` extension — tested); inline full-instructions fallback.
- **Phase 5 — MISSIONS.** Mission engine as pure logic (definitions, detection predicates, personalization — tested); TryIt rebuild; completion moment + finish screen.
- **Phase 6 — Analytics + personalized handoff.** Event additions; upsell `source` plumbing; funnel dashboard notes.
- **E2E:** extend `NumPadUITests` smoke (each step reachable/skippable; enable no-luck state via launch-arg simulation; claim flow idempotence).

**North-star: keyboard-enabled rate within first session.** Secondary: time-to-enable, mission-1 completion (aha proxy), claim rate by pack, upsell view→purchase by claimed pack.
