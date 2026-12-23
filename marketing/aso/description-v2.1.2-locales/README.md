# NumPad 2.1.2: localized App Store descriptions (DRAFT, Variant A)

**Status:** Draft only. Nothing has been uploaded to App Store Connect, submitted, or published.
**Drafted:** 2026-11-20
**Source:** `../description-v2.1.2-draft.md` §2, **Variant A ("as shipped today")**. Variant B wasn't localized because its claims depend on fixes that haven't been verified yet.

## Locales chosen and why

The ranking follows `../../aso-sales-audit/market-prioritization.csv`. Tone and terms follow `iap-localization-audit.md` (keep the same concept in every locale, add no marketing inflation, native script first). Every pack, theme and setting name matches the shipped in-app strings (`NumPad/<lang>.lproj/Localizable.strings`), so the listing uses the same words as the app.

| # | Locale | Prioritization row | Reason |
|---|---|---|---|
| 1 | en-CA | P1 USA and Canada (42.5% of 30-day revenue) | Part of the largest sales cluster. English variant, spelling only. |
| 2 | en-GB | P1 Europe (31.6%) | The most reusable language in the second-largest cluster. English variant, spelling only. |
| 3 | en-AU | P1 Asia Pacific (9.7%) | English-speaking part of the APAC cluster. English variant, spelling only. |
| 4 | zh-Hans | P1 Asia Pacific (9.7%) | The CSV names Chinese as the APAC priority ("Use Simplified and Traditional Chinese … early"). |
| 5 | zh-Hant | P1 Asia Pacific | Same row. Written for Taiwan usage (試算表, 剪貼簿, 程式). |
| 6 | es-ES | P2 Latin America (6.0%) | The CSV's Spanish locale code for this row. Written in neutral `tú` Spanish so it works across LatAm and Spain. |
| 7 | he | P2 Israel | The CSV gives a strong keyboard, forms and finance fit and says Hebrew is already localized. |
| 8 | pt-PT | P2 Portugal and Portuguese-speaking markets | The last P2 row with a named locale. |

**Not chosen, and worth considering next:**
- The CSV's P1 Europe row says to prioritize "the most reusable European languages" but doesn't name them. **de-DE and fr-FR** (both in `fastlane/metadata` and the app's lproj set) are probably worth more revenue than he/pt-PT. They weren't picked because the CSV ranks only he and pt-PT explicitly. Treat this as an open decision for the owner.
- P1 MENA + India (10.2%) has no single named locale in the CSV. It would be a multi-locale pass (ar-SA, hi, …).
- **es-MX and pt-BR** are separate App Store localizations. es-ES works for LatAm, but for es-MX swap "Mantén pulsado" for "Mantén presionado". pt-PT is **not** suitable for pt-BR.
- P3 rows (it, Nordics/Central Europe) were skipped.

## Character counts (description body only, limit 4,000)

| Locale | Chars | en-US delta |
|---|---|---|
| en-US (source) | 2,160 | — |
| en-CA | 2,160 | 0 |
| en-GB | 2,163 | +3 |
| en-AU | 2,163 | +3 |
| zh-Hans | 998 | — |
| zh-Hant | 987 | — |
| es-ES | 2,592 | — |
| he | 2,028 | — |
| pt-PT | 2,588 | — |

Counts are Unicode code points; the UTF-16 lengths are identical. The highest is 2,592, well under 4,000.

## English variant changes (spelling only)

- **en-GB / en-AU:** math → maths (section header, "Same maths engine", "maths notation"), milliliter → millilitre.
- **en-CA:** milliliter → millilitre only. Canadian English uses "math".
- The Siri phrases stay as written. They're the literal phrases registered in the source.

## Claims softened or adjusted (non-English locales)

1. **Siri phrases are marked as English-only** (zh-Hans, zh-Hant, es-ES, he, pt-PT). The en-US copy says the three phrases are "ready the moment the app is installed, with no setup." In 2.1.1 the App Shortcut phrases are literal English Swift source with no AppShortcuts string table. See the header comment in `.worktrees/rel-2.1.1-bugfix/NumPad/Libraries/AppIntents/NumPadShortcuts.swift:19-23`: "Localizing them per-locale would need Apple's dedicated AppShortcuts string-table mechanism as a follow-up." A Spanish phrase like "Calcular con NumPad" would therefore not work. Each translation quotes the English phrases and adds "(currently in English)". This is a softening, not a new claim. Also note that the app's own in-app Siri hint (`Localizable.strings` line 314 in es/zh) shows **translated** phrases that don't match what's registered. That's an app bug outside this task's scope, flagged here so it isn't copied into the listing.
2. **Decimal point kept as "." in "84.50*1.18" → 99.71 in every locale.** The live 2.1.x es-ES/pt-PT listings write "84,50*1,18". In 2.1.1 the comma-decimal path (`FeatureFlags.localeAwareSeparators`) is an experimental flag that's **off in production**, so the chip parses "." only. Localizing the example to commas would claim behavior that doesn't ship. This keeps the original claim. It isn't softened, but it's worth knowing before anyone "fixes" it.
3. **Cooking key labels kept in English** (tsp, tbsp, cup, ml) with a native gloss in parentheses (e.g. "cucharadita, cucharada, taza y mililitro"). The keys really are labeled in English (`PackKeys .cooking`, `SharedExtensions.swift:1004`), so a translated label would describe keys that don't exist. The same applies to the unit keys (cm … °F).
4. **Return key** is named the way each locale's iOS labels it (换行键 / 換行鍵 / Intro / Enter / Return), with "⏎" added as an unambiguous anchor. NumPad's own key label wasn't verified per locale.
5. **Liquid Glass:** "Liquid Glass" is kept as Apple's feature name. Chinese adds the localized form (液态玻璃 / 液態玻璃) in front of it. The theme names use the in-app strings (玻璃, Cristal, Vidro, זכוכית) instead of "Glass".
6. **"Pays for itself the first day"** is kept as idiomatic puffery at the same strength (值回票价 / 值回票價, se amortiza, paga-se, מחזיר את עצמו). Nothing was intensified.

No claim was added. The "Optional, stricter A" from the source doc (dropping the long-press "=" converter sentence) applies to every locale. If you take it, delete the matching sentence in each file:
- en-*: "With Units & Conversion, Cooking & Baking or Pro, long-press "=" to open the unit converter."
- zh-Hans: 拥有"单位与换算"…可打开单位换算器。
- zh-Hant: 擁有「單位與換算」…可開啟單位換算器。
- es-ES: Con Unidades y conversión… abrir el conversor de unidades.
- pt-PT: Com Unidades e Conversão… abrir o conversor de unidades.
- he: עם יחידות והמרה… פותחת את ממיר היחידות.

## Before upload

- Get a native speaker to proofread zh-Hans, zh-Hant, es-ES, pt-PT and he. These are careful drafts, not professional-reviewed copy.
- Check the Hebrew RTL rendering of the quoted Latin expressions in the App Store Connect preview.
- If the AppShortcuts string table ships in a later build, remove "(currently in English)" and quote the localized phrases instead.
