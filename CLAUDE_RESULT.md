# MOR-161 result — simulator App Store preview: live math + pack swap

**Status: DONE (staged only — nothing uploaded, nothing submitted, draft PR only).**

## Deliverable
- **File:** `marketing/video/out/sim-preview-live-math-pack-swap.mp4`
- **Duration:** 18.9s (inside the 15–20s limit)
- **Resolution:** 1320×2868 (native 6.9" portrait), H.264, 30fps, no audio
- **PR (draft, do not merge):** https://github.com/MoreVoltage/NumPad/pull/7
- **Branch:** `james/mor-161-simulator-app-store-preview-live-math-pack-swap` (pushed)

## Frame-checked acceptance
- [x] Keyboard on screen is NumPad (custom Math-pack layout from the first frame)
- [x] `1200*0.0825` typed in full, visible in the field
- [x] Live-math chip visible — computes live while typing (`= 96` → `= 98.4` → `= 99`)
- [x] Pack swaps to Finance via long-press pack-switch → picker → Finance ($ € £ ¥ ₹ ¢ % ‰ row)
- [x] 18.9s total, portrait, H.264

## How it was recorded
Headless `xcrun simctl io E4A85493… recordVideo --codec=h264` on **Shots-6.9** (iOS 26.5),
driven by a **local Maestro flow** (no Maestro Cloud) tapping by absolute screen coordinates —
the keyboard extension reports element bounds in its own local coordinate space, so
text-selector taps land at the top of the screen. The raw 48s capture was trimmed to the
23.7s action window and retimed a uniform 1.25× to 18.9s (`ffmpeg setpts`), libx264
high/4.0 `+faststart`.

The XCUI harness (`capture_sim_preview_live_math_pack_swap.sh` +
`testMOR161_liveMathPackSwapPreview`) was not used for the shipped take — the passing
manual capture was the deliverable — but its known failure modes are fixed in this branch
and documented for a future green run.

## Why every previous take failed (all three fixed here)
1. **The live-math chip could never appear while typing.** On the iOS 26.5 simulator
   runtime, `textDidChange`/`selectionDidChange` are NOT called back into the keyboard
   extension after its own `textDocumentProxy.insertText` — the chip's only triggers.
   Fix: `KeyboardViewController.tapped(_:)` now schedules the chip refresh directly.
2. **NumPad was never really enabled.** A hand-written `AppleKeyboards` plist entry shows
   the row in Settings (fooling the harness's idempotency check) but keyboard services
   ignore it — the globe stayed "Emoji". Fix: stripped the stale entry, re-enabled through
   the Settings UI (`test01_enableKeyboardInSettings`), which is now documented as the
   only valid path.
3. **The on-screen keyboard never rose under XCUI.** Simulator's global
   "Connect Hardware Keyboard" was on with no per-device override for Shots-6.9, so iOS
   suppressed the software keyboard (focused field, no keyboard, off-screen globe →
   `kAXErrorCannotComplete` on `press(forDuration:)`). Fix: per-device
   `ConnectHardwareKeyboard=0` + run headless; harness callout handling no longer taps
   outside the field (that resigned first responder mid-shot).

## Not done / left alone
- No App Store Connect upload, no submission, no merge (per ticket).
- `GROK_TASK_MOR161.md`, `run-grok.sh`, `marketing/video/out/_fail*` left untracked.
- The XCUI harness path should now pass end-to-end but was not re-verified after the final
  fixes; the shipped mp4 came from the Maestro path above.
