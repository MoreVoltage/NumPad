# OPUS_RESULT_VIDEO: App Store preview video (simulator evidence, local only)

**Branch:** `key/opus-preview-video`, based on `bbb121f6` (2.1.1 + PR #18 chip fix + PR #15 converter fix). **Product code:** unchanged. **Version/build:** unchanged. **Uploaded:** nothing.

## Result: RECORDED. The real extension was driven on a real simulator, with no faked or composited frames.
Outputs are in `~/NumPad-evidence/preview-video/`. They are not committed here.
- `numpad-preview-raw.mov`: untouched `simctl io recordVideo --codec=h264` capture, 36.1 s, 1206×2622.
- `numpad-preview-886x1920-30fps.mp4`: final cut, 29.53 s, 886×1920, 30 fps, H.264 High, no audio.
- 3 stills: `still-1-live-math-chip-96.png`, `still-2-converter-12-in-to-cm.png`, `still-3-inserted-30.48.png`.
- `NOTES.md`: per-segment timeline, exact commands, and caveats.

The video shows NumPad typing `12*8` in a host text field. The `= 96` chip appears with no extra tap, and tapping it inserts `96`. Then long-pressing `=` (Math pack) opens Convert at Default height, with readable Length/Mass/Temperature/Volume and unit labels. Typing `12` and picking in → cm, then tapping Insert, gives `96 30.48`.

## Commit (this branch)
`test: preview-video driver test (live math chip + converter)` adds a `PreviewVideoCaptureTests` class inside `NumPadUITests/ScreenshotCaptureTests.swift`. I put it in the existing file so I didn't have to edit project.pbxproj. It is test-only. Recording sync is optional and works through marker files in `$PREVIEW_MARKER_DIR` (pass `TEST_RUNNER_PREVIEW_MARKER_DIR` in xcodebuild's environment).

## Run
```
UDID=$(~/bin/sim-pool checkout --wait --owner $$)   # sim-pool-1, iPhone 17 Pro, iOS 26.5
TEST_RUNNER_PREVIEW_MARKER_DIR=/tmp/key-opus/p11-markers ~/bin/ai-gate run --heavy -- xcodebuild test \
  -workspace NumPad.xcworkspace -scheme NumPad -destination "id=$UDID" -parallel-testing-enabled NO \
  -derivedDataPath /tmp/key-opus/p11-dd -resultBundlePath /tmp/key-opus/p11c.xcresult \
  -only-testing:NumPadUITests/PreviewVideoCaptureTests/testPreviewVideo_liveMathThenConverter
~/bin/sim-pool return $UDID
```
→ **TEST SUCCEEDED** (1 test, 0 failures). The sim was returned, and `sim-pool status` showed both pool sims free afterwards. `pod install --deployment` was run first (no `Pods/`). It changed no tracked files.

## Caveats (details in NOTES.md)
- This is the simulator and a DEBUG build. The host is the app's debug typing surface, and its placeholder "NumPad debug typing surface" is visible in the opening frame. It is not a device recording.
- Pro is simulated with the DEBUG `entitle?pro=1` route. The converter needs Units or Cooking, or Pro.
- The chip sits in the keyboard's top bar (top-right, over `$`/`(`), not above the cursor.
- The converter is reached only by long-pressing `=`. While it's open, the number rows are visibly compressed at Default height. That is product behavior and was left as-is.
- The final MP4 is trimmed at the head and tail only, and scaled 1206×2622 → 886×1920, which is a ~0.3% horizontal stretch. There is no padding or overlay.
- **Things I found along the way.** (1) `-skipOnboarding` also suppresses the What's New sheet, so the keyboard's "What's New" pill stays and covers the Math row's `+`/`-` keys in every `-skipOnboarding` capture. That includes the PR #18 screenshots. This test clears it the user's way: it lets the sheet show and taps "Not now". (2) On a freshly wiped pool sim, NumPad only shows up in Settings → Add New Keyboard after the app has been launched once. The existing `ScreenshotCaptureTests` only work because they launch the app before calling `ensureKeyboardEnabled()`.
