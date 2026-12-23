# SIT 2.0.3 — QA-iPhone17

**SHA:** `949716e8` (`feat(2.0.3): What's New sheet, keyboard chip, one local notification`)  
**Worktree:** `/Users/jamespikover/NumPad/.worktrees/rel-2.0.3`  
**Sim:** QA-iPhone17 `37B2DC99-7B78-441D-9F09-220DA1D51CDD` (iOS 26.5)  
**Xcode:** `/Applications/Xcode.app` 26.6 (17F113)  
**Build:** Debug, `-derivedDataPath /tmp/numpad-203-sit-dd`  
**Not done:** archive, notarize, ASC upload, submit, Hebrew, Shots-6.9 (`E4A85493-77E0-4454-93D9-AECFB2CE3C01` stayed booted on the same typing surface)

Overall: **FAIL** (chip→deep link did not open the container). Sheet, chip visibility, notif ask, and no Stay-in-the-loop all passed.

## Results

| Check | Verdict | Notes |
|---|---|---|
| Sheet ("What's New in 2.0.3") | **PASS** | Auto-sheet on first-open without `-skipOnboarding`. Button a11y id `whatsnew.allow`. |
| Chip → `numpad://whats-new` | **FAIL** | Chip visible and tappable. Tap did not present the sheet. Full Access stayed off; keyboard `openURL` is a no-op without it. |
| Notif ask (`whatsnew.allow`) | **PASS** | Tapped "Allow a reminder". No loud system dialog (provisional/quiet OK). `whatsNewNotificationScheduled` = true. |
| No "Stay in the loop" | **PASS** | Asserted absent before and after Allow. EarlyBird UpdatesPreprompt did not appear. |

## What ran

1. Installed this SHA onto QA-iPhone17 via `simctl install` (no launch).
2. Enabled NumPad in Settings (`ensureKeyboardEnabled`). Notes is not installed on this sim; Safari from XCUITest returned to SpringBoard. Host used: debug typing surface with `-skipOnboarding` so `scheduleWhatsNewIfNeeded` could not consume the chip.
3. Switched to NumPad. Small **"What's New"** chip at top-leading (not the live-math `= …` chip).
4. Tapped the chip (a11y: *What's New. Opens NumPad to see this update and turn on a reminder.*). Sheet did not appear; chip stayed.
5. Relaunched **without** `-skipOnboarding`. After splash, auto-sheet presented.
6. Tapped **Allow a reminder**. Sheet dismissed to Home. No Stay-in-the-loop.
7. App-group after Allow: `whatsNewLastSeenVersion` = `2.0.3`, `whatsNewNotificationScheduled` = true.

`simctl openurl numpad://whats-new` on this UDID showed SpringBoard **Open in "NumPad"?** (known on this runtime; keyboard-side `openURL:` is the path that skips that dialog). Not used as a pass for chip→deep link.

## Screenshots

All under `/tmp/numpad-203-sit-screens/` (not for marketing, not committed):

| File | What |
|---|---|
| `03-whatsnew-chip.png` | Small "What's New" chip on the keyboard (not math chip) |
| `03b-chip-tap-no-sheet.png` | Same screen after chip tap — sheet did not open |
| `04-whatsnew-sheet.png` | "What's New in 2.0.3" + Allow a reminder / Not now |
| `06-after-allow.png` | Home after Allow a reminder; no Stay-in-the-loop |
| `01a-full-access-prompt.png` / `01b-full-access.png` | Full Access toggle still **off** |
| `07-deeplink-whats-new.png` | `simctl openurl` "Open in NumPad?" confirm |

XCResult: `/tmp/numpad-203-sit-dd/Logs/Test/Test-NumPad-2026.09.01_14-30-33--0700.xcresult`  
(`test00_sitWhatsNewChip` **TEST SUCCEEDED** via auto-sheet fallback; sit-only method was reverted and is not in git.)

## Why chip→deep link failed

`KeyboardViewController.openContainerApp` walks the responder chain to `openURL:` and **requires Full Access**. Settings → NumPad keyboard → Allow Full Access stayed off after the switch tap (confirmation never completed). Chip tap from an already-foreground container therefore did not present the sheet.

To re-sit chip→deep link: turn Full Access on (complete the system Allow), keep last-seen empty, raise NumPad from **another** app (not NumPad.app), tap the chip.
