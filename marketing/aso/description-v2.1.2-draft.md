# NumPad 2.1.2: en-US App Store description (DRAFT)

**Status:** Draft only. Nothing has been uploaded to App Store Connect, submitted, or posted.
**Drafted:** 2026-11-20
**Live baseline:** iTunes lookup API, app id 1072547160, version 2.1.1 (1,758 chars).
**Verified against:** 2.1.1 (15) capture notes plus the live 2.1.1 source (`.worktrees/rel-2.1.1-bugfix`, SHA 478430f5).

Two variants:
- **Variant A, as shipped today.** Every claim holds for 2.1.1 as captured or as written in the 2.1.1 source.
- **Variant B, after Key's fix.** Assumes the converter fits at the default keyboard height and the chip appears without the extra tap. Every sentence that depends on those fixes ends with **[needs fix verified]**. Delete the markers before upload. B is 2,266 characters without them.

---

## 1. Change log (live → draft)

Evidence shorthand:
- **NOTES** = `marketing/social/2026-11-posts/07-live-math-2-1-1/raw/CAPTURE_NOTES.md`
- **CAPS** = `marketing/social/2026-11-posts/07-live-math-2-1-1/captions.md` (honesty rules)
- **SRC** = `.worktrees/rel-2.1.1-bugfix/...` (2.1.1 source)

| # | Live claim | Change | Why | Evidence |
|---|---|---|---|---|
| 1 | "the answer floats above your cursor before you even reach for '='" | A: the answer "shows in a result chip on the keyboard." B: same wording plus "as you type" [needs fix verified]. | The chip sits at the top right of the **keyboard**, not above the host cursor. In the capture, typing alone didn't show it; an extra tap on the text field did. | NOTES clip A; still `raw/stills/A-live-math-chip.png` (chip "= 99.71" on the keyboard's top row); CAPS rule 1 |
| 2 | "a floating result chip appears above the cursor as you type … with zero extra taps" | A: "NumPad reads the expression in your text field … and shows the result in a chip at the top of the keyboard." No timing promise. B keeps "while you type, with no extra taps" [needs fix verified]. | Same as #1. The source refreshes the chip on `textDidChange`/`selectionDidChange`, which fits the capture: the field tap is a selection change. | NOTES clip A; SRC `Keyboard/KeyboardViewController.swift:312`, `:780` |
| 3 | Section header "LIVE MATH, WHILE YOU TYPE" | A: "LIVE MATH ON YOUR KEYBOARD". B keeps the live header. | The "while you type" timing isn't proven for 2.1.1. | NOTES clip A |
| 4 | "Units & Conversion — length, mass, temperature with a live offline converter" | A: the bullet now describes only the pack's keys, which are verified. B adds the converter back, reached by long-pressing "=" [needs fix verified]. | The converter isn't a pack of its own. It's the long-press "=" overlay, captured through the Math pack's "=". Its lower controls (units, Insert, Close) are clipped at the default height, so no conversion was shown. | NOTES clips B and C; still `C-longpress-converter.png`; SRC `PackKeys.symbols` (`SharedExtensions.swift:1003`) |
| 5 | "Cooking & Baking — fraction keys (½ ⅓ ¼) plus cups-to-millilitres converter" | A: fraction keys plus tsp/tbsp/cup/ml keys. B adds "cup, tbsp and tsp to milliliter conversion on long-press '='" [needs fix verified]. Neither variant says "recipe converter." | Same as #4. Only "½" being typed was captured. The volume category (cup/ml/tbsp/tsp) is in the source but was never shown working. US spelling "milliliter" replaces "millilitres". | NOTES clip B; SRC `UnitConverter.Category.volume` (`SharedExtensions.swift:960`), `PackKeys` `.cooking` (`:1004`) |
| 6 | "Long-press '=' for the unit and recipe converter" | A: "With Units & Conversion, Cooking & Baking or Pro, long-press '=' to open the unit converter." This says it opens, which was captured, and doesn't say "recipe". B: "pick an amount and units, then insert the result" [needs fix verified]. | Opening is captured, and so are the Length/Mass/Temperature/Volume selectors. Completing a conversion at default height isn't. The source requires Units & Conversion, Cooking & Baking, or Pro to open the overlay. | NOTES clip C; SRC `Monetization.isConversionOverlayReachable` (`SharedExtensions.swift:434`) |
| 7 | "six packs included" | "Six packs are available: unlock the ones you need, or get all of them with Pro, a one-time purchase." | The packs are in-app purchases (à la carte, or all of them with Lifetime Pro). They aren't included with the download. No prices are quoted and subscriptions aren't mentioned. | Repo `CLAUDE.md` § Monetization (non-consumable SKUs `numpad.pack.*`, `numpad.pro.lifetime`) |
| 8 | "PRO SHORTCUTS" header | "LONG-PRESS SHORTCUTS" | "Pro" is now the name of the paid tier, and the header made it sound like these shortcuts need Pro. The new header is plain description. | Repo `CLAUDE.md` § Monetization / Keyboard Overlays |
| 9 | "Long-press '0' for clipboard history" | Adds "(with Full Access on)". | Clipboard access in a keyboard needs Full Access, and the capture ran without it. | Repo `CLAUDE.md` Important Notes; NOTES "Full Access was not enabled" |
| 10 | "Every calculation lands on a running result tape you can revisit anytime" | "Calculations you insert land on a result tape: long-press Return to reuse one." | The tape records results inserted with "=" or the chip, keeps the last 20, and opens with a long-press on Return. "Every … anytime" overstated it. | SRC `KeyboardViewController.swift:531-532, 709, 1224`; `ResultTape.maxItems = 20` (`SharedExtensions.swift:1085`) |
| 11 | "NumPad speaks Siri: 'Calculate with NumPad,' 'Convert units with NumPad,' 'Calculate a tip with NumPad'" | Kept the phrases. "Speaks Siri" became "works with Siri". | All three phrases are in the source as zero-setup App Shortcuts, and the RC kill switch defaults to on. Siri was **not** captured (it can't be shown in Simulator), so this rests on source evidence only. | SRC `NumPad/Libraries/AppIntents/NumPadShortcuts.swift:34-52`; `SharedExtensions.swift:1460`; NOTES "Siri skipped" |
| 12 | "Same engine as the '=' key and Siri" | Kept. | The chip, the "=" key, and `CalculateIntent` all call `Calculator.evaluate`. | SRC `MathPreview.swift`, `KeyboardViewController.swift`, `CalculateIntent.swift` |
| 13 | "250-20%" example (no result stated) | Added "It handles percent the way receipts do: '250-20%' is 200." | This is the documented percent-natural rule in the source. It's a math-engine claim; the chip was only captured with 84.50*1.18. | SRC `SharedExtensions.swift:777-782, 906-909` |
| 14 | "On the latest iOS, the optional Glass theme uses real Liquid Glass, matched for light and dark mode" | "On iOS 26, the optional Glass themes (Pro) use real Liquid Glass, in light and dark versions." | There are two themes (Glass and Glass Dark), both premium, and Liquid Glass is gated on iOS 26. | NOTES clips E-light/E-dark; SRC `KeyboardViewController.swift:557` (`#available(iOS 26.0, *)`); `CLAUDE.md` § Themes |
| 15 | "A custom keyboard with the layout you choose — full keypads, compact rows, your arrangement" | "With Pro, build your own custom keyboard around the numpad: add a top row and up to two side columns, fill them with the keys you want, and drag keys to rearrange them. Left- or right-handed." | The editor has a fixed numpad plus an optional top row and up to two columns. "Full keypads, compact rows" isn't something it offers. Drag reordering was captured. The custom keyboard is a Pro feature. | NOTES clip D; `CLAUDE.md` § Custom Keyboard (v2) |
| 16 | Opening example "1200*0.0825" | Changed to the captured "84.50*1.18" → 99.71. | This lets the hero line match real footage. | NOTES clip A |
| 17 | Pack bullets | Added verified key lists (currency glyphs, ⅔ ¾ ⅛, binary prefix, the unit keys). | These are concrete, verifiable, and add to keyword coverage. | SRC `PackKeys.symbols` (`SharedExtensions.swift:1003-1011`) |

Kept unchanged, since they're true or plain puffery: "Type a number, get an answer.", the tax + tip and snippets long-presses, "Every pack works offline" (static key rows, no network), "pays for itself the first day."

---

## 2. Variant A: "as shipped today" (2,160 characters)

```
Type a number, get an answer.

NumPad puts a full numeric keypad and calculator right inside your iPhone keyboard. Type "84.50*1.18" in any app and the answer, 99.71, shows in a result chip on the keyboard. Tap the chip and the expression is replaced by the answer.

LIVE MATH ON YOUR KEYBOARD
NumPad reads the expression in your text field, whether that's "84.50*1.18", "250-20%" or "3*12+40", and shows the result in a chip at the top of the keyboard. It handles percent the way receipts do: "250-20%" is 200. Same math engine as the "=" key and Siri.

KEYBOARDS FOR YOUR ACTUAL WORK
Swap in a specialty key layout for what you're doing. Six packs are available: unlock the ones you need, or get all of them with Pro, a one-time purchase.
• Finance: currency symbols ($ € £ ¥ ₹) for fast price entry
• Symbols & Science: π, √, ^, ° and math notation
• Programmer: hex and binary prefixes plus bitwise operators
• Date & Time: today's date or the current time in one tap
• Units & Conversion: length, mass and temperature keys (cm, m, km, in, ft, mi, kg, lb, °C, °F)
• Cooking & Baking: fraction keys (½ ⅓ ¼ ⅔ ¾ ⅛) plus tsp, tbsp, cup and ml (milliliter) keys

LONG-PRESS SHORTCUTS
Long-press "%" for a two-step tax + tip calculator. Long-press "." for reusable text snippets. Long-press "0" for clipboard history (with Full Access on). With Units & Conversion, Cooking & Baking or Pro, long-press "=" to open the unit converter. Calculations you insert land on a result tape: long-press Return to reuse one.

BUILT FOR THE LATEST iOS
NumPad works with Siri: "Calculate with NumPad," "Convert units with NumPad," and "Calculate a tip with NumPad" are ready the moment the app is installed, with no setup. Every pack works offline. On iOS 26, the optional Glass themes (Pro) use real Liquid Glass, in light and dark versions.

YOUR LAYOUT, YOUR CALL
With Pro, build your own custom keyboard around the numpad: add a top row and up to two side columns, fill them with the keys you want, and drag keys to rearrange them. Left- or right-handed. If you enter numbers anywhere (payments, spreadsheets, expenses, code, recipes), NumPad pays for itself the first day.
```

**Optional, stricter A:** if you don't want to advertise a converter whose controls are clipped at the default height, delete the sentence `With Units & Conversion, Cooking & Baking or Pro, long-press "=" to open the unit converter.` That drops "converter" to 0 occurrences. The only conversion wording left would then be the Siri phrase "Convert units with NumPad."

---

## 3. Variant B: "after Key's fix" (2,371 characters with markers / 2,266 without)

```
Type a number, get an answer.

NumPad puts a full numeric keypad and calculator right inside your iPhone keyboard. Type "84.50*1.18" in any app and the answer, 99.71, appears in a result chip on the keyboard as you type. [needs fix verified] Tap the chip and the expression is replaced by the answer.

LIVE MATH, WHILE YOU TYPE
Start any expression, like "84.50*1.18", "250-20%" or "3*12+40", and the result shows up in a chip at the top of the keyboard while you type, with no extra taps. [needs fix verified] It handles percent the way receipts do: "250-20%" is 200. Same math engine as the "=" key and Siri.

KEYBOARDS FOR YOUR ACTUAL WORK
Swap in a specialty key layout for what you're doing. Six packs are available: unlock the ones you need, or get all of them with Pro, a one-time purchase.
• Finance: currency symbols ($ € £ ¥ ₹) for fast price entry
• Symbols & Science: π, √, ^, ° and math notation
• Programmer: hex and binary prefixes plus bitwise operators
• Date & Time: today's date or the current time in one tap
• Units & Conversion: cm, m, km, in, ft, mi, kg, lb, °C and °F keys, plus a length, mass and temperature converter on long-press "=" [needs fix verified]
• Cooking & Baking: fraction keys (½ ⅓ ¼ ⅔ ¾ ⅛), tsp, tbsp, cup and ml keys, plus cup, tbsp and tsp to milliliter conversion on long-press "=" [needs fix verified]

LONG-PRESS SHORTCUTS
Long-press "%" for a two-step tax + tip calculator. Long-press "." for reusable text snippets. Long-press "0" for clipboard history (with Full Access on). Long-press "=" for the offline unit converter: pick an amount and units, then insert the result. [needs fix verified] Calculations you insert land on a result tape: long-press Return to reuse one.

BUILT FOR THE LATEST iOS
NumPad works with Siri: "Calculate with NumPad," "Convert units with NumPad," and "Calculate a tip with NumPad" are ready the moment the app is installed, with no setup. Every pack works offline. On iOS 26, the optional Glass themes (Pro) use real Liquid Glass, in light and dark versions.

YOUR LAYOUT, YOUR CALL
With Pro, build your own custom keyboard around the numpad: add a top row and up to two side columns, fill them with the keys you want, and drag keys to rearrange them. Left- or right-handed. If you enter numbers anywhere (payments, spreadsheets, expenses, code, recipes), NumPad pays for itself the first day.
```

Before B ships:
1. Re-capture the chip on the 2.1.2 build and confirm it appears from typing alone, with no field tap.
2. Confirm the converter's lower controls (unit row, Insert, Close) are fully visible at the **default** iPhone height.
3. Do one full cups → ml conversion and Insert. Do one length conversion and Insert.

If only one fix lands, use A's wording for the other feature. The [needs fix verified] markers show which sentences go with which fix: the chip (paragraph 1 and Live Math) and the converter (the two pack bullets and the long-press "=" sentence).

---

## 4. Keyword-coverage check

Counts are case-insensitive, word-prefix matches. The tool was `/tmp/numpad-desc-tools/kw.py`, run against the live lookup JSON and the two drafts. Note that App Store search doesn't index the description field. These terms matter for web/Google indexing and for conversion on the product page. Search ranking comes from the title, subtitle, and keyword field, which are unchanged here.

| Term | Live | A | B | Note |
|---|---|---|---|---|
| numpad | 6 | 8 | 7 | |
| calculator | 2 | 2 | 2 | |
| keyboard | 3 | 6 | 5 | |
| numeric keypad | 1 | 1 | 1 | |
| iphone | 1 | 1 | 1 | |
| math | 2 | 3 | 3 | |
| percent | 0 | 1 | 1 | new |
| tax / tip | 1 / 2 | 1 / 2 | 1 / 2 | |
| snippets | 1 | 1 | 1 | |
| clipboard history | 1 | 1 | 1 | |
| result tape | 1 | 1 | 1 | |
| converter | 3 | 1 | 2 | A: the one sentence that opens it (0 under the stricter A) |
| convert* | 4 | 2 | 3 | |
| unit* | 3 | 4 | 4 | |
| length / mass / temperature | 1 / 1 / 1 | 1 / 1 / 1 | 1 / 1 / 1 | A keeps these via the Units key bullet |
| milliliter (was "millilitres") | 1 | 1 | 1 | spelling changed to en-US |
| cup* | 1 | 1 | 2 | |
| recipe* | 2 | 1 | 1 | dropped "recipe converter"; kept "recipes" use case |
| fraction | 1 | 1 | 1 | |
| finance / currency / price | 1 / 1 / 1 | 1 / 1 / 1 | 1 / 1 / 1 | |
| symbols / science | 2 / 1 | 2 / 1 | 2 / 1 | |
| programmer / hex / bitwise | 1 / 1 / 1 | 1 / 1 / 1 | 1 / 1 / 1 | |
| date / time | 2 / 2 | 2 / 3 | 2 / 3 | |
| cooking / baking | 1 / 1 | 2 / 2 | 1 / 1 | |
| siri | 2 | 2 | 2 | |
| offline | 2 | 1 | 2 | |
| liquid glass | 1 | 1 | 1 | |
| custom keyboard | 1 | 1 | 1 | |
| layout | 3 | 2 | 2 | |
| payments / spreadsheets / expenses / code | 1 each | 1 each | 1 each | |
| number pad / forms | 0 / 0 | 0 / 0 | 0 / 0 | From `aso-sales-audit/keyword-research.csv`, missing from live too; candidates for the keyword field, not added here |

**Result:** Variant B covers every live term. Variant A covers every live term except lower counts of "converter", "recipe" and "offline", and it adds "percent". Neither variant removes a term entirely, except "converter" under the stricter A.

**Length:** live 1,758 · A 2,160 · B 2,266 (clean). All are well under the 4,000-character limit.

---

## Open items for James / Key
- Siri phrases and "250-20% is 200" are backed by source code only, not captured footage. Siri can't be shown in Simulator.
- The capture used a debug Pro entitlement. Pack, Glass and custom-keyboard claims are marked as paid (Pro or a one-time purchase) in the copy.
- The What's New chip overlapped pack-key labels in the capture (NOTES). That doesn't affect the copy, but it matters for any new screenshots.
