# GROK_RESULT — iPad App Store screens from iPad Simulator

Draft PR: **https://github.com/MoreVoltage/NumPad/pull/8**
Branch: `james/ipad-app-store-sim-screenshots` (not merged, not submitted to ASC)

## Simulator UDIDs

| Role | Name | UDID | Used |
| --- | --- | --- | --- |
| Capture | Shots-iPad129 (iPad Pro 12.9" 6th gen, iOS 26.5) | `81C3FC04-C3C8-498B-B157-44B6AFD58886` | yes |
| Listed, unused | QA-iPad-Pro-13 (iPad Pro 13" M4, iOS 26.5) | `5B976E69-A682-4406-BCFD-BCA93FC96352` | no |
| Forbidden | Shots-6.9 | `E4A85493-77E0-4454-93D9-AECFB2CE3C01` | **not touched** |
| Forbidden | QA-Matrix-Bumble-iPad | `54316D57-6552-40D3-BB8F-BE640E2604DB` | **not touched** |

Derived data: `/tmp/numpad-ipad-shots-dd`

## Raws (`marketing/raw/ipad/`)

All six are XCUI `XCUIScreen` captures from Shots-iPad129. Native size **2048×2732** (not 1320-wide iPhone). Not produced by `generate_ipad_raws.py`.

| File | Pixels | Contents |
| --- | --- | --- |
| `01-hero.png` | 2048×2732 | Quarterly numbers host + full-width NumPad |
| `02-checkout.png` | 2048×2732 | Checkout form + full-width NumPad |
| `03-taxtip.png` | 2048×2732 | Dinner total + Math pack + TAX/TIP **trailing side panel** |
| `04-clipboard.png` | 2048×2732 | Invoice notes + Clipboard History **trailing side panel** |
| `05-packs.png` | 2048×2732 | Programmer pack, black theme, code host |
| `06-themes.png` | 2048×2732 | Theme picker (Deep Purple selected) + live preview |
| `_contact_sheet.png` | 2454×546 | Six raws in a row |

## Slide 03 panel / keyboard (pixel-measured)

`03-taxtip.png` @2x (1pt = 2px on this 12.9" sim):

- Trailing TAX/TIP panel: **720px = 360pt** (matches `sidePanelWidth`)
- Keyboard container width: **2048px = 1024pt** (≥ 700pt)
- Keys region left of panel: **1308px = 654pt**
- Not a phone pad with empty margin

## Composed slides

`python3 marketing/generate_app_store_screenshots.py --ipad-only` (en only):

- `marketing/app-store/ipad-13/*-2064x2752.png` — 6 files, 2064×2752
- `marketing/app-store/ipad-12.9/*-2048x2732.png` — 6 files, 2048×2732

`render_slide_ipad` fed `IPAD_RAW / slug.png` (these Simulator captures).

## Blockers

None for the six raws or the composed English iPad slides.

Locale-specific `ipad-13-<locale>/` trees were not regenerated (`--ipad-only` defaulted to `en`). No ASC upload. Draft PR only.

Did not commit `GROK_TASK_IPAD_SHOTS.md` or `run-grok.sh`.
