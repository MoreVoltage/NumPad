# Sit NumPad 2.0.3 on QA-iPhone17 — do not archive, do not upload

Work ONLY in /Users/jamespikover/NumPad/.worktrees/rel-2.0.3 @ 949716e8.
DO NOT edit dirty ~/NumPad main.
DO NOT touch Shots-6.9 (E4A85493-77E0-4454-93D9-AECFB2CE3C01).
DO NOT archive, notarize, upload to ASC, or submit. Sit only.
DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer (GM Xcode.app, not Xcode-beta).
-derivedDataPath /tmp/numpad-203-sit-dd
Sim: QA-iPhone17 UDID 37B2DC99-7B78-441D-9F09-220DA1D51CDD (iOS 26.5). Boot it if needed.

## Sit order (chip before container, or chip is gone)

WhatsNew.markSeen() runs when the sheet presents. If you open the NumPad app first, the 1s delayed auto-sheet consumes the chip.

1. Build+install this SHA (Release if practical, Debug OK for UI smoke) onto QA-iPhone17. Do not erase other sims.
2. Enable the NumPad keyboard in Settings (existing test01_enableKeyboardInSettings / ensureKeyboardEnabled). Do NOT leave NumPad.app in the foreground long enough for scheduleWhatsNewIfNeeded (1s) to present the sheet.
3. Open Notes or the debug typing surface, switch to NumPad. Confirm the small "What's New" chip (not the live-math "= …" chip). Screenshot.
4. Tap the chip. It must openContainerApp(numpad://whats-new). Confirm the 2.0.3 What's New sheet ("What's New in 2.0.3", button accessibility id whatsnew.allow). Screenshot.
5. Confirm the EarlyBird alert title "Stay in the loop" does NOT appear.
6. Tap "Allow a reminder" (whatsnew.allow). System permission dialog may appear; provisional/quiet is OK. Screenshot after.
7. If you still need a first-open-without-chip path: reset the app group last-seen (or reinstall), skip onboarding with -skipOnboarding, wait ~1s, confirm auto sheet. Optional if step 4 already showed the sheet.

Write SIT_RESULT.md: pass/fail each of sheet, chip→deep link, notif ask, no Stay-in-the-loop. Paths to screenshots. Do not commit GROK_TASK / run-grok / SIT screenshots unless they belong in marketing (they do not).

Utility only. No Hebrew. No submit.
