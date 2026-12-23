# NumPad 2.1.2: en-US App Store description (DRAFT r2)

**Status:** Draft only. Nothing has been uploaded to App Store Connect, submitted, or posted.
**Revised:** 2026-11-20 from `description-v2.1.2-draft.md`. Applies the Astra review (`description-v2.1.2-review-astra.md`).
**Verified against:** the 2.1.1 source at `.worktrees/rel-2.1.1-bugfix` (478430f5), plus `raw/CAPTURE_NOTES.md` for clip 07.

- **Variant A, as shipped today.** Every claim holds for 2.1.1 as captured or as written in the 2.1.1 source.
- **Variant B, after Key's fix.** Sentences that depend on the chip fix or the converter-height fix end with **[needs fix verified]**. Delete the markers before upload.

---

## 1. Astra edits: applied / rejected

Every edit was checked against source at 478430f5 before it went in. Nothing was rejected outright. One edit was applied with a wording change (row 3).

| # | Astra edit | Decision | Source check |
|---|---|---|---|
| 1 | Tagline "Type a number, get an answer." → "Calculate right on your number pad." (A and B) | **Applied** | `MathPreview.swift:69-78`: `decide` returns nil when there are fewer than two operands ("a bare number like "42" has nothing to compute"). A single number doesn't produce an answer. |
| 2 | Percent and engine: "Take 20% off 250 by typing "250-20%" to get 200. The preview, the "=" key, and the Calculate with NumPad Siri shortcut use the same math engine." (A and B) | **Applied** (kept the draft's quoted-key style) | `SharedExtensions.swift:777-782`: in percent-natural math, `+`/`-` with a percent apply it to the left operand, so 250-20% = 200. `CalculateIntent.swift:38` calls `Calculator.evaluate`. `ConvertUnitsIntent` and `TipIntent` don't, so naming only the Calculate shortcut is the accurate claim. |
| 3 | Packs: "Math comes with NumPad. Buy any of these six specialty packs individually, or unlock all six with a one-time **Lifetime Pro** purchase." | **Applied with a change:** "…a one-time **NumPad Pro** purchase." | `SharedExtensions.swift:280-298`: `.default/.math/.math2` are base packs ("included in the paid download"), and six packs have `numpad.pack.*` IDs. Confirmed: there are no subscription SKUs in the catalog (`:276`). **Changed:** the user-facing name in the app is "NumPad Pro" (`Localizable.strings` "NumPad Pro", "Unlock NumPad Pro — %@"). "Lifetime" appears only in the product ID and code comments, so the store page shouldn't introduce a tier name the app never shows. |
| 4 | "Long-press "%" to calculate tax and tip." / "With Full Access and clipboard history enabled, long-press "0" to see recently copied text." | **Applied** | `TaxTipView.swift:13-57`: tax and tip are two segmented rows in a single overlay with one Insert, so "two-step" was misleading. `KeyboardViewController.swift:1022`: `guard hasFullAccess, UserPrefs.clipboardHistoryEnabled`. |
| 5 | Result tape: "With the result tape enabled, long-press Return to reuse a recent answer you inserted with the "=" key or the result chip." | **Applied** | `KeyboardViewController.swift:531` (long-press Return only if `UserPrefs.lastResultTape`), `:709` ("="), `:1224` (chip). `conversionView(_:didCompute:)` at `:1163` does **not** write to the tape, which confirms Astra's adjacency concern. (Siri's Calculate also feeds the tape, `CalculateIntent.swift:43`. The copy doesn't claim it, so it stays true.) |
| 6 | Siri: "Try 'Calculate with NumPad,' 'Convert units with NumPad,' or 'Calculate a tip with NumPad' in Siri. These shortcuts need no custom setup." | **Applied** | `NumPadShortcuts.swift:35, 43, 52` has all three exact phrases. `CalculateIntent.swift:35` (and the Convert/Tip intents) guard on `FeatureFlags.isAppIntentsActive` (RC && local, `SharedExtensions.swift:587-595`), so "the moment the app is installed" overpromised. |
| 7 | Custom layout and closing (key library, drag into order, handedness + use cases; drops "pays for itself the first day") | **Applied** | `CustomKeyboardConfig.swift:18-20` (`topRow`/`column1`/`column2`), `Handedness.swift:7` (`left, right`), `CustomKeyboardKeyLibrary.swift` exists, drag is in capture D. The "pays for itself" line has no evidence behind it. |
| A1 | Opening: "In Messages, try "84.50*1.18" with NumPad. If the result chip hasn't appeared, tap the text field at the end of the expression. Tap the chip to replace the expression with 99.71." | **Applied** | CAPTURE_NOTES clip A (field tap triggered the chip). `KeyboardViewController.swift:312-320`: the chip refreshes on `selectionDidChange` as well as `textDidChange`. *Owner note:* the line reads like a known-issue workaround on the product page. If that's unwanted, use the stricter wording in §4. |
| A2 | Live Math first sentence: "The chip at the top of the keyboard previews arithmetic immediately before the cursor, including expressions such as "3*12+40"." | **Applied** | `MathPreview.swift:73-78` (`textBeforeCursor`, trailing expression). `KeyboardViewController.swift:765/781` gates. |
| A3 | Converter: "With Units & Conversion, Cooking & Baking, or Pro unlocked, long-press the "=" key on the Math layout to open the offline unit converter." | **Applied** | `KeyboardViewController.swift:520` + `isConversionOverlayReachable` (`SharedExtensions.swift:434`). `UnitConverter.convert` is pure local math (`:981`). "=" is on the Math row (`Item.swift:114`). It's also on Symbols & Science (`SharedExtensions.swift:1009`), so "on the Math layout" is *a* free route that works, not the only one. The claim is still true. |
| B1 | Opening: "In Messages, type "84.50*1.18" with NumPad to see 99.71 in a chip at the top of the keyboard. Tap the chip to replace the expression with the answer." | **Applied** + marker on the first sentence | Depends on the chip fix. |
| B2 | Heading "LIVE MATH AS YOU TYPE" / "With Live Math Preview on, type an expression such as "3*12+40" to preview the answer without tapping the text field." | **Applied** + markers on the heading **and** the sentence | "Live Math Preview" is the real toggle label (`StoreViewController.swift:348`) and defaults to on (`SharedExtensions.swift:488`). Astra noted the heading was unmarked in r1, so it's marked now. |
| B3 | Units bullet: "…plus offline conversion for length, mass, and temperature" | **Applied** + marker | `UnitConverter.Category` units (`SharedExtensions.swift:955-957`). |
| B4 | Cooking bullet: "…Convert US cups, tablespoons, or teaspoons to milliliters." | **Applied** + marker | `SharedExtensions.swift:974-976`: "US customary cooking measures". Cooking unlocks `.volume` only (`:453-455`). |
| B5 | Converter: "…long-press the "=" key on the Math layout to open the unit converter. Enter an amount, choose units from your unlocked categories, then tap Insert." | **Applied**. The marker goes on the second sentence only | Opening is captured (clip C), so it's verified for A already. The Insert path (`KeyboardViewController.swift:1163`) is clipped at the default height and depends on the fix. "Unlocked categories" matches `entitledConversionCategories` (`:445-457`). |
| K | Keyword-loss note (converter 3→1→2, convert* 4→2→3, recipe* 2→1→1, offline 2→1→2, layout 3→2→2) | **Accepted as a note** | Informational. r2 counts are in §5. |

---

## 2. Variant A: "as shipped today"

```
Calculate right on your number pad.

NumPad puts a full numeric keypad and calculator right inside your iPhone keyboard. In Messages, try "84.50*1.18" with NumPad. If the result chip hasn't appeared, tap the text field at the end of the expression. Tap the chip to replace the expression with 99.71.

LIVE MATH ON YOUR KEYBOARD
The chip at the top of the keyboard previews arithmetic immediately before the cursor, including expressions such as "3*12+40". Take 20% off 250 by typing "250-20%" to get 200. The preview, the "=" key, and the Calculate with NumPad Siri shortcut use the same math engine.

KEYBOARDS FOR YOUR ACTUAL WORK
Swap in a specialty key layout for what you're doing. Math comes with NumPad. Buy any of these six specialty packs individually, or unlock all six with a one-time NumPad Pro purchase.
• Finance: currency symbols ($ € £ ¥ ₹) for fast price entry
• Symbols & Science: π, √, ^, ° and math notation
• Programmer: hex and binary prefixes plus bitwise operators
• Date & Time: today's date or the current time in one tap
• Units & Conversion: length, mass and temperature keys (cm, m, km, in, ft, mi, kg, lb, °C, °F)
• Cooking & Baking: fraction keys (½ ⅓ ¼ ⅔ ¾ ⅛) plus tsp, tbsp, cup and ml (milliliter) keys

LONG-PRESS SHORTCUTS
Long-press "%" to calculate tax and tip. Long-press "." for reusable text snippets. With Full Access and clipboard history enabled, long-press "0" to see recently copied text. With Units & Conversion, Cooking & Baking, or Pro unlocked, long-press the "=" key on the Math layout to open the offline unit converter. With the result tape enabled, long-press Return to reuse a recent answer you inserted with the "=" key or the result chip.

BUILT FOR THE LATEST iOS
Try "Calculate with NumPad," "Convert units with NumPad," or "Calculate a tip with NumPad" in Siri. These shortcuts need no custom setup. Every pack works offline. On iOS 26, the optional Glass themes (Pro) use real Liquid Glass, in light and dark versions.

YOUR LAYOUT, YOUR CALL
With Pro, build a custom keyboard around the numpad. Add a top row and up to two side columns, choose keys from the key library, and drag them into order. Choose a left- or right-handed layout for entering payments, updating spreadsheets, tracking expenses, writing code, or measuring ingredients for recipes.
```

---

## 3. Variant B: "after Key's fix"

```
Calculate right on your number pad.

NumPad puts a full numeric keypad and calculator right inside your iPhone keyboard. In Messages, type "84.50*1.18" with NumPad to see 99.71 in a chip at the top of the keyboard. [needs fix verified] Tap the chip to replace the expression with the answer.

LIVE MATH AS YOU TYPE [needs fix verified]
With Live Math Preview on, type an expression such as "3*12+40" to preview the answer without tapping the text field. [needs fix verified] Take 20% off 250 by typing "250-20%" to get 200. The preview, the "=" key, and the Calculate with NumPad Siri shortcut use the same math engine.

KEYBOARDS FOR YOUR ACTUAL WORK
Swap in a specialty key layout for what you're doing. Math comes with NumPad. Buy any of these six specialty packs individually, or unlock all six with a one-time NumPad Pro purchase.
• Finance: currency symbols ($ € £ ¥ ₹) for fast price entry
• Symbols & Science: π, √, ^, ° and math notation
• Programmer: hex and binary prefixes plus bitwise operators
• Date & Time: today's date or the current time in one tap
• Units & Conversion: cm, m, km, in, ft, mi, kg, lb, °C, and °F keys, plus offline conversion for length, mass, and temperature [needs fix verified]
• Cooking & Baking: fraction keys (½ ⅓ ¼ ⅔ ¾ ⅛) and tsp, tbsp, cup, and ml keys. Convert US cups, tablespoons, or teaspoons to milliliters. [needs fix verified]

LONG-PRESS SHORTCUTS
Long-press "%" to calculate tax and tip. Long-press "." for reusable text snippets. With Full Access and clipboard history enabled, long-press "0" to see recently copied text. With Units & Conversion, Cooking & Baking, or Pro unlocked, long-press the "=" key on the Math layout to open the unit converter. Enter an amount, choose units from your unlocked categories, then tap Insert. [needs fix verified] With the result tape enabled, long-press Return to reuse a recent answer you inserted with the "=" key or the result chip.

BUILT FOR THE LATEST iOS
Try "Calculate with NumPad," "Convert units with NumPad," or "Calculate a tip with NumPad" in Siri. These shortcuts need no custom setup. Every pack works offline. On iOS 26, the optional Glass themes (Pro) use real Liquid Glass, in light and dark versions.

YOUR LAYOUT, YOUR CALL
With Pro, build a custom keyboard around the numpad. Add a top row and up to two side columns, choose keys from the key library, and drag them into order. Choose a left- or right-handed layout for entering payments, updating spreadsheets, tracking expenses, writing code, or measuring ingredients for recipes.
```

Marker map: **chip fix** = paragraph 1 + the Live Math heading + the Live Math first sentence. **Converter fix** = the Units bullet, the Cooking bullet, and the "Enter an amount… Insert" sentence. If only one fix lands, swap in Variant A's wording for the other feature.

Before B ships (unchanged from r1, plus Astra's addition):
1. On the 2.1.2 build, typing the example alone (no field tap) produces a tappable chip.
2. Both unit selectors, Insert, and Close are reachable at the **default** iPhone height.
3. One volume (cup → ml) and one length conversion actually reach the host field via Insert. Test with a Cooking-only and a Units-only entitlement too (category scoping).

---

## 4. Optional stricter A

- To avoid the workaround sentence on the product page, replace A's paragraph 1 example with: `Type "84.50*1.18" and the answer, 99.71, appears in a result chip at the top of the keyboard. Tap the chip to replace the expression with the answer.` **Only** do this after re-checking whether the chip appears without the field tap on the shipping build. Clip A doesn't support it as-is.
- Dropping the converter sentence from A removes the noun "converter" entirely (Astra's point). Not recommended.

---

## 5. Character counts and keyword deltas

Counted with Python `len()` over the fenced bodies, including internal line breaks. The same method reproduces r1's 2,160 / 2,371 / 2,266, so the numbers compare like for like.

| Body | r1 | r2 | Spare vs 4,000 |
|---|---:|---:|---:|
| Variant A | 2,160 | **2,313** | 1,687 |
| Variant B, with markers (6) | 2,371 | **2,544** | n/a (don't upload) |
| Variant B, clean | 2,266 | **2,418** | 1,582 |

Keyword deltas, r1 → r2 (case-insensitive, word-prefix; live counts are in r1 §4):

| Term | A r1 → r2 | B r1 → r2 (clean) | Note |
|---|---|---|---|
| number pad | 0 → 1 | 0 → 1 | New, from the tagline (it was in keyword-research.csv and absent from live) |
| calculator | 2 → **1** | 2 → **1** | Lost "tax + tip calculator". Live had 2. Optional, still accurate: `Long-press "%" for the tax and tip calculator.` restores it. |
| percent | 1 → **0** | 1 → **0** | The word "percent" is gone. "20%" is still in the copy. Live had 0, so this is no loss against live. |
| converter | 1 → 1 | 2 → **1** | B now says "offline conversion" in the Units bullet. Live had 3. |
| convert* | 2 → 2 | 3 → 3 | |
| offline | 1 → **2** | 2 → 2 | A regains parity with live (2) |
| layout | 2 → **4** | 2 → **4** | Above live (3) |
| math | 3 → 5 | 3 → 6 | |
| keyboard | 6 → 5 | 5 → 4 | Live had 3 |
| recipe* | 1 → 1 | 1 → 1 | |

All other r1-tracked terms are unchanged (tax/tip, snippets, clipboard, result tape, Siri, Liquid Glass, custom keyboard, milliliter, fraction, numeric keypad, and the pack names and glyphs).

---

## Open items for James / Key
- **Owner call (A1):** the "If the result chip hasn't appeared, tap the text field" line is accurate, but it advertises a workaround. See §4.
- "NumPad Pro" replaces Astra's "Lifetime Pro" (row 3). If the ASC display name for `numpad.pro.lifetime` is something else, match it.
- The Siri phrases and "250-20%" = 200 still rest on source evidence only, not footage.
- The capture used a debug Pro entitlement. The copy labels the paid features.
