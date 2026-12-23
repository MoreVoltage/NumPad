# iPad App Store screens from iPad Simulator (real UI)

You are Grok Build on James's Mac. Work ONLY in this worktree:
/Users/jamespikover/NumPad/.worktrees/ipad-app-store-shots
Branch: james/ipad-app-store-sim-screenshots
Base: origin/master.

DO NOT edit /Users/jamespikover/NumPad main (dirty grok/usability-qwerty-ipad-kiosk).
DO NOT boot, install to, or otherwise touch simulator Shots-6.9 UDID E4A85493-77E0-4454-93D9-AECFB2CE3C01. Claude is using it for MOR-161.
DO NOT run generate_ipad_raws.py to produce the deliverable (that is PIL pretending to be iPad).
DO NOT upload to App Store Connect. Do not Add for Review. Draft PR only.
Utility only. No Jewish content. No "smarter than Apple". No glide.

## Goal
Recreate the six iPad App Store screens from the **iPad Simulator**. Real app UI: real colors, real sizing, real iPad side-panel layout. Not scaled iPhone art.

## Devices
- iPad Pro 13": QA-iPad-Pro-13 UDID 5B976E69-A682-4406-BCFD-BCA93FC96352 (iOS 26.5)
- iPad Pro 12.9": Shots-iPad129 UDID 81C3FC04-C3C8-498B-B157-44B6AFD58886 (iOS 26.5)
Unique -derivedDataPath /tmp/numpad-ipad-shots-dd
Do not hijack QA-Matrix-Bumble-iPad.

## Six slides (same concepts as marketing/app-store)
Raw filenames in marketing/raw/ipad/ (replace existing PIL fakes):
1. 01-hero.png — numbers-without-slowdowns
2. 02-checkout.png — faster-forms
3. 03-taxtip.png — tax-and-tip. **Hard fail unless** the capture shows the real iPad 360pt trailing side-panel AND keyboard width >= 700pt. Not a phone keyboard with empty margin.
4. 04-clipboard.png — paste-recent-numbers (clipboard/side panel with recent numbers)
5. 05-packs.png — pro-packs-for-work
6. 06-themes.png — your-numpad-your-style

Then rebuild composed slides:
python3 marketing/generate_app_store_screenshots.py --ipad-only
That writes marketing/app-store/ipad-13/ and ipad-12.9/.
render_slide_ipad must be fed these Simulator captures (IPAD_RAW / slug.png). Never a phone screenshot.

Also write a contact sheet of the six raws at marketing/raw/ipad/_contact_sheet.png.

## How
Use XCUI / simctl io screenshot on the iPad sims. Existing helpers: NumPadUITests/ScreenshotCaptureTests.swift, UITestSupport.swift, DebugDeepLinkRoute (entitle, typing, editor, height, preset). Enable the NumPad keyboard on the iPad sim (test01_enableKeyboardInSettings) without touching Shots-6.9.

Portrait captures. Prefer native iPad screenshot size; if needed, crop/letterbox to 2048x2732 for raws that render_slide_ipad expects. Do not stretch a 1320-wide iPhone shot.

Verify from pixels before calling it done:
- Each raw is wider than an iPhone 6.9 shot (not 1320px wide).
- Slide 03 shows a trailing side panel (~360pt) beside a wide keyboard (>=700pt), not a narrow phone pad.

## Ship
Commit on this branch. Do not commit GROK_TASK / run-grok.sh.
Push and gh pr create --draft.
Title: chore(marketing): iPad App Store screens from iPad Simulator
Body: real sim captures, not generate_ipad_raws.py; no ASC upload.
Write GROK_RESULT.md with: paths, pixel sizes, PR URL, which sim UDIDs, confirmation slide 03 panel/keyboard widths, any blocker.

Do not merge. Do not submit.
