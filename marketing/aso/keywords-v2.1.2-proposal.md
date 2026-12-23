# NumPad en-US — Keyword Field + Subtitle Proposal (v2.1.2)

**Status:** DRAFT ONLY — nothing has been entered in App Store Connect. Needs the owner's approval.
**Prepared:** 2026-11-20 · **Locale:** en-US · **Scope:** the `keywords` field (100 chars) and the `subtitle` (30 chars). The title is out of scope.

---

## 1. Pre-registered protocol

> I wrote this section and saved it to disk **before** reading any candidate rows in
> `keyword-research.csv`, the plan docs, the live listing or the description draft. The only thing
> I had seen was the CSV header
> (`keyword,locale,search_intent,evidence,priority,recommended_use`, 19 data rows). Nothing below
> was changed after the candidates were scored. If a rule turned out to be awkward, the awkwardness
> is reported in §6 ("Protocol deviations"). The rule itself was not edited.

### 1.1 Data limitations, declared up front
- The CSV has **no search-volume, difficulty or current-rank numbers**. Its evidence is qualitative.
  The proposal is therefore a ranked hypothesis, not a forecast. No numeric lift will be claimed.
- No third-party ASO tool or App Store Connect analytics will be queried, because this is a
  draft-only, read-only task.

### 1.2 Candidate pool
Every distinct term in (a) the CSV rows for en-US or all locales, (b) the current live keyword field
and subtitle (if it can be recovered from the docs), and (c) terms explicitly proposed in
`keyword-update-plan.md`, `product-page-optimization-plan.md` and `custom-product-pages-v3.md`.
Multi-word phrases are split into single tokens for the keyword field, because Apple combines
tokens across the title, subtitle and keyword field.

### 1.3 Hard gates (pass/fail — a failed gate removes the term, whatever its score)
| # | Gate | Rule |
|---|------|------|
| G1 | **Backable** | The term describes a capability that ships in the app today (verified in source, not just in docs). Conversion may be described as a feature of the Units/Cooking packs or the "=" overlay. It must **never** be implied to be a standalone "converter pack". Unshipped or flag-off features (for example NumPad Type/QWERTY while it is gated) fail. |
| G2 | **No competitor or third-party brands** | No other apps' or companies' brand names, and no Apple trademarks used as keywords (iPhone, iPad, Siri, etc.). |
| G3 | **No duplication** | Words already in the **title** or **proposed subtitle** are removed from the keyword field. Singular/plural duplicates are also removed: keep one form only. |
| G4 | **Not wasted** | Exclude "app", "free", category names ("utilities", "productivity"), the brand "numpad" and stop-words. |
| G5 | **Format** | Keyword field ≤ 100 characters, comma-separated, **no spaces** anywhere. Subtitle ≤ 30 characters. Count with `wc -m` / `printf %s … \| wc -c`. |
| G6 | **Description consistency** | A term that the v2.1.2 description draft contradicts, or never supports, is flagged. It is not removed, because Apple doesn't index the description. |

### 1.4 Scoring rubric (each criterion scored 0–3; the weights are fixed)
| Criterion | Weight | 0 | 1 | 2 | 3 |
|-----------|-------:|---|---|---|---|
| **S1 Intent fit**: a searcher using the term would want NumPad | ×3 | unrelated | tangential | adjacent need | direct need (numeric/calculator keyboard) |
| **S2 Evidence**: strength of the CSV `evidence` cell | ×2 | none | assumption or opinion only | competitor/listing observation | measured (ASC data, observed rank or autocomplete) |
| **S3 Source priority**: the CSV `priority` cell (or the plan doc's priority, if the term isn't in the CSV) | ×2 | not listed or drop | low | medium | high |
| **S4 Combination value**: forms a plausible search phrase with title/subtitle words | ×2 | none | weak | one strong phrase | several strong phrases |

Maximum score = 3×3 + 3×2 + 3×2 + 3×2 = **27**.

### 1.5 Thresholds (fixed now)
- **Include:** score ≥ **17**.
- **Reserve** (used only to fill leftover characters, best first): **12–16**.
- **Cut:** ≤ **11**.
- **Packing order:** included terms are sorted by *score ÷ characters (+1 for the comma)*, descending,
  and added greedily until the next term no longer fits in 100 characters. Remaining space is then
  filled from the reserve list in the same order. Ties are broken by the higher S1, then the shorter term.
- **Subtitle:** must contain the **highest-scoring term that is not already in the title**. The
  rest is filled with the next-highest terms that read as natural English within 30 characters.
  Every word used in the subtitle is then removed from the keyword field (G3).
- **Change bar:** a current keyword is replaced only if the replacement outscores it by **≥ 3
  points**. This avoids churning rankings the app may already hold.

### 1.6 Post-release success criteria (fixed before release)
Measured in App Store Connect → App Analytics, Source = App Store Search, en-US storefront.
The comparison is 28 days before vs. 28 days after the version goes live:
- **Success:** search impressions **+10%** or more, and search tap-through (product page views ÷
  impressions) not down by more than 1 percentage point.
- **Revert trigger:** search impressions **−10%** or worse, or search-sourced units −15% or worse.
- **Otherwise:** inconclusive. Keep the change and re-read the numbers at 56 days.
- These criteria can't be changed after the data arrives.

---

## 2. Inputs actually used

| Input | What it gave |
|---|---|
| iTunes lookup (`id=1072547160`, `country=us`, fetched 2026-11-20) | **Live title: `NumPad: Calculator Keyboard`**, v2.1.1, Productivity, 4.16★ (232 ratings). The lookup API doesn't return the subtitle or keywords. |
| `fastlane/metadata/en-US/{name,subtitle,keywords}.txt` (last changed in `e61c0530`, 2026-07-05) | Best available record of the current subtitle and keywords. **Caution:** its `name.txt` says `NumPad: Your Number Keyboard`, which ≠ the live title, so these files are **stale relative to ASC**. Check the live subtitle and keywords in ASC (read-only) before acting. Don't run `deliver` from these files as they are, because it would revert the title. |
| `aso-sales-audit/keyword-research.csv` | 11 en-US rows (the other 8 are other locales and out of scope). |
| `keyword-update-plan.md` | English master cluster. Adds `pin`, `otp` to the pool. |
| `product-page-optimization-plan.md`, `custom-product-pages-v3.md` | No new en-US terms. Both cite CSV rows (number pad/keyboard, numeric keypad, forms, spreadsheet, calculator, tax tip, finance, clipboard history). |
| `description-v2.1.2-draft.md` (Variant A) | Used for G1 (the converter is clipped at the default height, so it isn't claimable yet) and G6 (description consistency). |
| Source check | `KeyboardType.packs` = math, math2, finance, symbols, programmer, datetime, units, cooking (`NumPad/Libraries/Keyboard.swift:212`). `ClipboardHistoryView` and `TaxTipView` are wired in `Keyboard/KeyboardViewController.swift:1388,1481`. The conversion overlay is reachable only through Units/Cooking/Pro (`:655`). It is **not** a pack. |

## 3. Current vs proposed

| Field | Current (fastlane en-US; live unverified) | Chars | **Proposed** | Chars |
|---|---|---:|---|---:|
| Title (out of scope) | `NumPad: Calculator Keyboard` (live) | 27 | *unchanged* | 27 |
| Subtitle | `Fast numbers, forms & finance` | 29 | **`Number Keypad, Forms & Finance`** | **30** |
| Keywords | `numpad,number pad,calculator,keyboard,math,finance,programmer,unit converter,tip calculator,ipad` | 96 | **`pad,tax,tip,numeric,spreadsheet,programmer,math,history,clipboard`** | **65** |

How the format checks were done: lengths were counted with Python `len()`. The proposed keyword field has no spaces.
The current field breaks G5 in spirit: it has 3 spaces, and 4 of its tokens (`numpad`, `calculator`, `keyboard`, `finance`)
duplicate words already in the title or subtitle.

**Searchable vocabulary after the change.** Apple combines tokens across the title, subtitle and keywords:
numpad · calculator · keyboard · number · keypad · forms · finance · pad · tax · tip · numeric ·
spreadsheet · programmer · math · history · clipboard. This covers every en-US CSV phrase: number pad,
number keyboard, numeric keypad, calculator keyboard, spreadsheet keyboard, forms keyboard, clipboard
history, tax tip keyboard, finance keyboard, programmer keyboard. It also covers the current phrases tip
calculator, math, and programmer, plus new combinations such as tax calculator, programmer calculator and
number keypad.

## 4. Scoring (per §1.3–1.5)

Mapping from the CSV `priority` column to S3: `1`→3 (high), `2`→2 (medium). A term found only in a plan doc with no priority gets 1. A term found only in the current field gets 0.

| Token | Source | Gates | S1 ×3 | S2 ×2 | S3 ×2 | S4 ×2 | **Score** | Band | Placement |
|---|---|---|---:|---:|---:|---:|---:|---|---|
| numpad | CSV, title | **G3/G4 fail** (title, brand) | | | | | — | — | title already |
| calculator | CSV, title | **G3 fail** (title) | | | | | — | — | title already |
| keyboard | CSV, title | **G3 fail** (title) | | | | | — | — | title already |
| number | CSV (number pad/keyboard) | pass | 3 | 2 | 3 | 3 | **25** | Include | **subtitle** |
| keypad | CSV (numeric keypad) | pass | 3 | 1 | 3 | 3 | **23** | Include | **subtitle** |
| numeric | CSV (numeric keypad) | pass | 3 | 1 | 3 | 3 | **23** | Include | keywords |
| pad | CSV (number pad) | pass | 2 | 2 | 3 | 2 | **20** | Include | keywords |
| spreadsheet | CSV | pass | 2 | 2 | 3 | 2 | **20** | Include | keywords |
| forms | CSV | pass; **G6 flag** (Variant A never says "forms") | 2 | 2 | 3 | 2 | **20** | Include | **subtitle** |
| tax | CSV (tax tip keyboard) | pass | 2 | 1 | 2 | 3 | **18** | Include | keywords |
| tip | CSV, current | pass | 2 | 1 | 2 | 3 | **18** | Include | keywords |
| programmer | CSV, current | pass | 2 | 1 | 2 | 3 | **18** | Include | keywords |
| finance | CSV, current | pass | 2 | 1 | 2 | 2 | **16** | Reserve | **subtitle** (see §6 D3) |
| clipboard | CSV (clipboard history) | pass (needs Full Access; the description says so) | 2 | 1 | 2 | 2 | **16** | Reserve | keywords |
| math | current | pass (Math pack is free; live-math chip) | 3 | 0 | 0 | 3 | **15** | Reserve | keywords |
| history | CSV (clipboard history) | pass | 1 | 1 | 2 | 2 | **13** | Reserve | keywords |
| unit | current | **G1 fail (for now)**: converter controls are clipped at the default height (description draft §1 #4–6) | 2 | 0 | 0 | 3 | 12 | (Reserve) | Alternative 2 only |
| converter | current | **G1 fail (for now)**, same reason; must never be framed as a pack | 2 | 0 | 0 | 3 | 12 | (Reserve) | Alternative 2 only |
| pin | update plan | **G1 fail**: PIN fields are usually secure text entry, where iOS forces the system keyboard, so NumPad can't appear there | — | — | — | — | — | — | dropped |
| otp | update plan | **G1 fail**: one-time-code AutoFill is a system-keyboard feature, and NumPad has no OTP capability to back the term | — | — | — | — | — | — | dropped |
| ipad | current | **G2 fail** (Apple trademark) | — | — | — | — | — | — | dropped |
| fast | current subtitle | pass | 1 | 0 | 0 | 1 | **5** | Cut | dropped |

**Subtitle derivation (§1.5).** The top non-title token is `number` (25). The next is `keypad`, which ties with `numeric` at 23 and wins
the tie-break as the shorter term. `numeric` and `pad` can't be added to "Number Keypad" without making the phrase redundant, so they were skipped. `forms`
(20) comes next. Then each of `tax`, `tip` and `programmer` (18) was tried in turn:
- "…Forms & Tax" reads like tax-preparation software, which is a claim risk, so it was rejected.
- "…Forms & Tips" reads as "advice", which isn't natural, so it was rejected.
- "…Forms & Programmer" is 33 characters, so it was rejected.

The next candidates were `finance` and `clipboard`, tied at 16. `finance` wins the tie-break as the shorter term, giving `Number Keypad, Forms & Finance` (30/30).

**Keyword packing (§1.5).** Here is the score ÷ (chars+1) for each included term, highest first:
- pad 5.0
- tax 4.5
- tip 4.5
- numeric 2.9
- spreadsheet 1.7
- programmer 1.6

That uses 42 characters. Reserve terms were then added in the same order: math 3.0, history 1.6, clipboard 1.6. The result is
**65 characters**. **35 characters are left unused** because the pre-registered pool ran out; see §8.

## 5. Rationale per term

- **number** (subtitle): this is the highest-scoring generic. Paired with `pad` (keywords), `keypad` (subtitle) and `keyboard`
  (title), it covers "number pad", "number keypad" and "number keyboard", which are three CSV priority-1 phrases. The subtitle carries more ranking weight than the keyword field.
- **keypad** (subtitle): completes "numeric keypad" (CSV priority 1, and the description's own phrase) and "number
  keypad". It replaces "fast", which scored 5.
- **forms** (subtitle, kept from the current subtitle): matches the workflow intent that the CPP v3 workflow and spreadsheet pages are
  built around. *G6 flag:* the Variant A description never uses the word "forms". Consider adding it to the "If you enter
  numbers anywhere (…)" list before upload. That would be a change to the draft, which I haven't made.
- **finance** (subtitle, kept): covers "finance keyboard" and "finance calculator", and supports the Finance pack IAP.
  Keeping it avoids churn on a term the app may already rank for.
- **pad**: needed so "number pad" (CSV priority 1) still matches now that `number` has moved to the subtitle. "keypad" doesn't match "pad".
- **numeric**: covers "numeric keypad" and "numeric keyboard".
- **tax, tip**: combined with the title's "calculator", they cover "tip calculator" and "tax calculator", which are backed by the long-press "%"
  overlay. Splitting the old "tip calculator" phrase into tokens frees space without losing that phrase.
- **spreadsheet**: covers "spreadsheet keyboard" (CSV priority 1). The description says "spreadsheets".
- **programmer**: covers "programmer keyboard" and "programmer calculator" (Programmer pack: hex/binary prefixes,
  bitwise operators).
- **math**: covers "math keyboard" and "math calculator" (free Math pack plus the live-math chip). Kept from the current field.
- **clipboard, history**: cover "clipboard history" (long-press "0"). The description already discloses the Full Access requirement.
- **Removed:** `ipad` (trademark), `unit converter` (not claimable until the clipped-controls fix is verified, and never as a
  pack), `numpad`/`calculator`/`keyboard` (already indexed through the title), `pin`/`otp` (not backable), `fast` (low value).

## 6. Protocol deviations and interpretations (declared, not hidden)

- **D1. S2 anchors.** No CSV evidence cell is a measured, term-specific signal, so S2 never reached 3. I applied the anchors as follows:
  - "App Store Search is the largest product-page source" and "Existing screenshots…/Current screenshots and analytics…" are
    listing or ASC observations that aren't specific to the term, so they score **2**.
  - "Matches the app's primary use case", "…is a real feature" and "…is a differentiator" say
    nothing about search demand, so they score **1**.
- **D2. Token inheritance.** A token takes S2/S3 from the strongest CSV phrase that contains it. S1/S4 are judged
  per token.
- **D3. Change bar scope.** I read "replaced" as "removed from all of the indexed fields". Moving a current term
  between the subtitle and the keyword field isn't a replacement. Under this reading, no current term that passes the gates is dropped except `fast`
  (5), which was displaced by `keypad` (23, a +18 gap, which clears the bar).
- **D4. Naturalness** in the subtitle rule involved judgment (rejecting "& Tax" and "& Tips"). Both rejections and the reasons for them are shown in §4.

No threshold, weight or gate was changed after the candidates were seen.

## 7. Expected tradeoffs

- **Upside:** every priority-1 en-US phrase in the CSV now matches across the fields. Previously, "numeric keypad"
  and "spreadsheet keyboard" had no matching tokens anywhere in the indexed fields. About 35 characters
  (`numpad`, `calculator`, `keyboard`, `finance`, plus commas) went to words already indexed through the title or subtitle.
- **Subtitle risk:** the current subtitle starts with the low-value "Fast numbers". The proposed one is more keyword-dense but a
  little less of a benefit statement. It may cost some tap-through even if impressions rise. The 1-point tap-through floor in §1.6 is the
  guard against this.
- **Converter traffic loss:** dropping `unit converter` gives up any rank the app has for converter searches. I can't
  quantify this, because there's no rank data. It can be recovered with Alternative 2 once the fix is verified.
- **iPad:** removing `ipad` may reduce matches on "ipad number keyboard"-type queries. The app is still listed for
  iPad, and the trademark risk outweighs the gain.
- **Unused capacity:** 35 characters are left empty. This is cautious, following "don't expand just because space is available" in the keyword
  plan, but it has an opportunity cost (§8).
- **Attribution noise:** if this change ships together with the new description and screenshots, the §1.6 readout can't
  separate their effects. The keyword plan prefers shipping title/subtitle and keyword changes separately for the same reason.
  Shipping the keywords first, or holding the subtitle back a version, keeps the attribution clean.
- **No volume data:** every score is qualitative. Treat this as a structured hypothesis, not a forecast.

## 8. Alternatives

### Alternative 1: Spreadsheet-led (the runner-up subtitle path, same scores)
| Field | Value | Chars |
|---|---|---:|
| Subtitle | `Number Pad for Spreadsheets` | 27 |
| Keywords | `keypad,numeric,tax,tip,forms,finance,programmer,math,history,clipboard` | 70 |

The subtitle score sum is 65, against 84 for the primary. Choose this one if the `numpad-spreadsheet` CPP and data-entry Search Ads
become the main acquisition bet. Its benefit statement is clearer than the primary's. In exchange, `finance` and `forms` move down
to the keyword field, so the subtitle carries less weight for finance intent.

### Alternative 2: Primary + converter (conditional; use only after the 2.1.2 converter fix is verified)
| Field | Value | Chars |
|---|---|---:|
| Subtitle | `Number Keypad, Forms & Finance` | 30 |
| Keywords | `pad,tax,tip,numeric,spreadsheet,programmer,math,history,clipboard,unit,converter` | 80 |

`unit` and `converter` (12 each, reserve band) pass G1 only once the description draft's checklist items 2–3
pass: the controls are visible at the default height, and a full conversion plus Insert works. This alternative pairs only with **Variant B** of
the description, which presents the converter as the long-press "=" overlay unlocked by Units & Conversion, Cooking &
Baking or Pro. It is never presented as a converter pack.

### Not proposed: filling the remaining characters
The description backs further terms that were **not** in the pre-registered pool: `currency`, `hex`, `fraction`,
`snippets`, `percent`, `decimal`. Adding any of them now would be post-hoc. If the owner wants the space used, I suggest
adding these terms to the CSV with evidence and re-running this protocol as a new, dated pre-registration.

## 9. Before anyone applies this
1. Read the **live** en-US subtitle and keywords in ASC (read-only) and confirm they match the "current" column. Re-run §4 if
   they don't.
2. Fix or exclude the stale `fastlane/metadata/en-US/name.txt` before any `deliver` run, because it would revert the live title.
3. Record the 28-day pre-period baseline (§1.6) on the day the version goes live.
