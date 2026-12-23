# NumPad 2.1.1 social capture notes

Captured/verified: 2026-11-10 09:15 PM PST

## Build and simulator
- Source worktree: /Users/jamespikover/NumPad/.worktrees/rel-2.1.1-bugfix
- SHA: 478430f5b9cc3c886bc2e95e10d8f573b2a30c1c; branch james/rel-2.1.1-bugfix (live 2.1.1 line, base 11296b01).
- App Info.plist verified: marketing 2.1.1, build 15; bundle com.morevoltage.NumPad.
- Debug simulator rebuild of the LIVE source, not the signed App Store device IPA. Xcode 26.6 (17F113), /Applications/Xcode.app.
- Build succeeded into separate DerivedData /tmp/numpad-211-social-dd. No pod install needed.
- Dedicated clean simulator NumPad-Social-211: iPhone 17 Pro, iOS 26.5 (23F77), UDID 513CCECB-C775-45C9-8F8A-EBB374067412.
- Status bar: 9:41, charged 100%, four cellular bars, three Wi-Fi bars.
- NumPad keyboard added through real Settings > General > Keyboard > Keyboards > Add New Keyboard. Full Access was not enabled.
- Pro content captured with this build's existing DEBUG entitlement override (-debugRoute entitle?pro=1). This represents paid/Pro content, not a claim it is all free. No Glide, QWERTY, Studio, conversion-experiment, or owner feature flag was enabled.
- Actual host is Messages with the simulator's seeded dummy +1 (888) 555-1212 conversation. Only unsent draft input; no message sent. Notes is not installed on this runtime (application-info provider returned nil for com.apple.mobilenotes).

## Output format
- All MP4s: 1080x1920 (9:16), H.264, yuv420p, 30 fps, no audio, CRF 18; proportional scaling and black pillarbox, no crop.
- Original simctl H.264 MOVs retained alongside MP4s at 1206x2622.
- MP4 conversion adds a 0.5-second first-frame hold and 1-second last-frame hold. No speedups, invented UI, overlays, or composited results.
- These are intentionally raw takes, not final social edits. A and B are longer than the target beats because real typing, navigation and waits are preserved.
- Every MP4 was probed and fully decoded successfully with ffmpeg. Six PNG stills reviewed in stills/.
- The shipped first-run What's New chip remains visible at the keyboard's upper-left and overlaps some pack-key labels; not digitally removed.

## Clips

### A-live-math-chip
- Path: /Users/jamespikover/NumPad/marketing/social/2026-11-posts/07-live-math-2-1-1/raw/A-live-math-chip.mp4
- Duration: 24.767 seconds; 1080x1920, 30 fps, H.264, no audio.
- Still: /Users/jamespikover/NumPad/marketing/social/2026-11-posts/07-live-math-2-1-1/raw/stills/A-live-math-chip.png
- In Messages, real NumPad key taps type 84.50*1.18; the actual result chip shows 99.71; hold, tap chip, expression is replaced by 99.71. IMPORTANT: ordinary typing did not reveal the chip in this simulator run. An additional tap on the message field triggered it (visible in this take). The chip sits at the upper-right of the KEYBOARD, below the message field, NOT floating above the host cursor. Do not present this footage as proof of the unqualified above-cursor/as-you-type caption.

### B-pack-switch
- Path: /Users/jamespikover/NumPad/marketing/social/2026-11-posts/07-live-math-2-1-1/raw/B-pack-switch.mp4
- Duration: 26.633 seconds; 1080x1920, 30 fps, H.264, no audio.
- Still: /Users/jamespikover/NumPad/marketing/social/2026-11-posts/07-live-math-2-1-1/raw/stills/B-pack-switch.png
- Finance -> Date & Time -> Date key inserts Nov 10, 2026 -> Units & Conversion keys -> Math -> long-press = shows Convert -> Cooking & Baking -> ½ inserted. GAP: conversion overlay is reached through Math =, not a made-up converter key in Units. Extra navigation and genuine pauses retained for Shelf to trim. Converter clipping matches C.

### C-longpress-converter
- Path: /Users/jamespikover/NumPad/marketing/social/2026-11-posts/07-live-math-2-1-1/raw/C-longpress-converter.mp4
- Duration: 7.733 seconds; 1080x1920, 30 fps, H.264, no audio.
- Still: /Users/jamespikover/NumPad/marketing/social/2026-11-posts/07-live-math-2-1-1/raw/stills/C-longpress-converter.png
- Real long-press of Math pack = opens Convert. Title, Amount, Length/Mass/Temperature/Volume selectors and partial unit row are visible. GAP: at the shipped default iPhone keyboard height, the lower converter/unit/Insert/Close controls are visibly clipped; this is an honest capture, not a demonstration of a complete recipe conversion. No layout fix or experimental conversion flag applied.

### D-custom-editor
- Path: /Users/jamespikover/NumPad/marketing/social/2026-11-posts/07-live-math-2-1-1/raw/D-custom-editor.mp4
- Duration: 6.033 seconds; 1080x1920, 30 fps, H.264, no audio.
- Still: /Users/jamespikover/NumPad/marketing/social/2026-11-posts/07-live-math-2-1-1/raw/stills/D-custom-editor.png
- Real Custom Keyboard editor: long-press and drag comma from first right-column slot to last. Verified comma frame y=224.67 -> y=328.67 and final order period, Space, comma. No gap to requested rearrangement.

### E-glass-light
- Path: /Users/jamespikover/NumPad/marketing/social/2026-11-posts/07-live-math-2-1-1/raw/E-glass-light.mp4
- Duration: 5.833 seconds; 1080x1920, 30 fps, H.264, no audio.
- Still: /Users/jamespikover/NumPad/marketing/social/2026-11-posts/07-live-math-2-1-1/raw/stills/E-glass-light.png
- Actual Glass theme on the real Messages-hosted NumPad keyboard with system light appearance. Existing customized right column and Cooking & Baking row remain visible. E deliberately split into two clips.

### E-glass-dark
- Path: /Users/jamespikover/NumPad/marketing/social/2026-11-posts/07-live-math-2-1-1/raw/E-glass-dark.mp4
- Duration: 6.033 seconds; 1080x1920, 30 fps, H.264, no audio.
- Still: /Users/jamespikover/NumPad/marketing/social/2026-11-posts/07-live-math-2-1-1/raw/stills/E-glass-dark.png
- Actual Glass Dark theme on the real Messages-hosted NumPad keyboard with system dark appearance. Existing customized right column and Cooking & Baking row remain visible. E deliberately split into two clips.

## Skipped and handoff cautions
- Siri skipped as requested: cannot be demonstrated honestly in Simulator.
- Do not publish the current captions unchanged as if the capture verified a chip floating above the cursor or a preview appearing solely from typing: A differs as described. captions.md was NOT edited.
- C demonstrates opening the shipped converter, not a successful unit/recipe conversion, because the controls clip on this simulator/default height.
- Pro entitlement simulation is documented above; no purchase or ASC/TestFlight operation occurred.

## Source and action integrity
- Tracked worktree clean at 478430f5 before capture and after completion. The only untracked item is the pre-existing RELEASE_RESULT.md, intentionally ignored per brief.
- Temporary XCUITest capture methods were compiled via SmokeTests.swift and restored byte-for-byte before recording. No application source or project file changed; no commits or pushes.
- Capture automation and logs remain outside the source worktree under /Users/jamespikover/numpad-211-social/. Successful retake run: capture-retakes-test.log; successful final theme run: capture-test.log. Initial discarded takes are outside raw/ in that scratch directory.
- Initial pack automation needed a list-scroll correction; the final B retake passed. Initial test-result finalization stalled after tests completed; that xcodebuild process was terminated, then the successful retake runs completed normally.
- captions.md SHA256 unchanged: c144bf43e241bedaa5928e8e810c26a0f4241f6c4d0c920a05857b690b232999.
- No messages, posts, uploads, TestFlight, App Store Connect, reviews, or submissions were performed. Simulator is left booted in dark appearance for inspection.
