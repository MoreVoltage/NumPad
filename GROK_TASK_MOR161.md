# MOR-161 — Simulator App Store preview: live math + pack swap

You are Grok Build on James's Mac. Produce the preview in THIS worktree only.
Repo worktree: /Users/jamespikover/NumPad/.worktrees/mor-161-preview
Branch: james/mor-161-simulator-app-store-preview-live-math-pack-swap
Base: origin/master. Do NOT edit /Users/jamespikover/NumPad main (dirty).
Do NOT upload to App Store Connect. Do NOT submit. Draft PR only.
No face. No smarter than Apple. No glide. No autocorrect claims. Utility voice only. No Jewish content.

Linear: https://linear.app/morevoltage/issue/MOR-161

## Shot
15-20 second App Store preview recorded from the iOS Simulator (not the rendered motion-graphics commercial in marketing/video/build_commercial.py). That commercial is not the deliverable for this ticket; App Review wants captured footage.

Sequence:
1. Keyboard visible in a text field (Notes is fine).
2. Type 1200*0.0825 so the live-math result chip appears (1200 times 8.25 percent tax).
3. Then swap the pack to Finance or Cooking so the layout change is obvious.
4. Stop at 15-20 seconds. No extra scenes. No claims of intelligence.

## How
- Use simulator Shots-6.9 UDID E4A85493-77E0-4454-93D9-AECFB2CE3C01 (iOS 26.5). Do not hijack QA-Matrix-Bumble or ScreenshotRig. Prefer Shots-6.9.
- Build/install this worktree's NumPad + Keyboard onto that sim. Unique -derivedDataPath /tmp/numpad-mor-161-dd.
- Enable the NumPad keyboard in the simulator (there may already be an E2E / XCUI harness or debug deep link — use it).
- Record with xcrun simctl io UDID recordVideo --codec=h264.
- Export a store-legal iPhone preview. Portrait 1080x1920 (or the current 6.9 inch ASC preview size if the repo already documents one). 15-20s. H.264.
- Drop the file at marketing/video/out/sim-preview-live-math-pack-swap.mp4 (create dirs if needed). Add a short note in marketing/video/README.md that this file is the simulator capture for MOR-161 and must not be uploaded until James authorizes.

## Do not
- Do not use build_commercial.py output as the deliverable.
- Do not upload to ASC / Transporter / Fastlane deliver.
- Do not spend Maestro Cloud.
- Do not show settings screens as the hero (legacy v1-v6 captures did that; skip).

## Ship
- Commit the mp4 plus any small capture script/README on this branch.
- Push and gh pr create --draft. Title: chore(marketing): simulator App Store preview live math + pack swap
- Write /Users/jamespikover/NumPad/.worktrees/mor-161-preview/GROK_RESULT.md with: file path, duration, resolution, PR URL, how it was recorded, any blocker.

Do not merge. Do not submit. Do not message anyone.
