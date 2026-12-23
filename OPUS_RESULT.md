# OPUS_RESULT — converter overlay clipped at default keyboard height

**Branch:** `key/opus-converter-clip-fix` (based on live 2.1.1 `478430f5`)
**Commit:** `ef949a0d` fix(keyboard): converter overlay fits default keyboard height
**Version/build:** unchanged (2.1.1 / 15). Nothing pushed.

## Root cause
`ConversionView` (Math pack → long-press "=") is installed by `KeyboardViewController.installOverlayAbove`
into a top band that is 50% of the keyboard height. At the default iPhone height (300pt) that band is 150pt, with
~126pt usable after insets. The view stacked one control per row (title, amount, category, from, to, Insert,
Close) and needed ~294pt. From/To, Insert and Close ended up below the fold inside a small scroll view, so in
practice a conversion couldn't be finished.

## Fix (Keyboard/Views/ConversionView.swift only, no behavior changes elsewhere)
- Compact layout using the same controls, fonts and colors:
  - Row 1: `Convert` title | Amount field | Insert | Close (buttons keep their ≥44pt height)
  - Row 2: Category segmented control
  - Row 3: From segmented → To segmented, side by side at equal widths
  - Vertical inset 12→8pt, row spacing 8→6pt, and the extra 12pt content bottom pad is gone. Content height is now ~120pt, which fits the 126pt viewport.
- The scroll view stays as a fallback for shorter bands (e.g. landscape).
- The iOS 26+ scroll-edge fade is hidden (`topEdgeEffect`/`bottomEdgeEffect`, behind `#available(iOS 26.0, *)`).
  Without this, the header row looked washed out because it now sits at the scroll view's top edge.
- `KeyboardViewController`, the band fraction, the keyboard height and the other overlays are all unchanged.

## Test
- New: `NumPadTests/ConversionViewLayoutTests.swift` (6 tests). It lays out the real `ConversionView` at the
  default band (300 × 0.5 = 150pt tall, width minus the 10pt band insets) for every iPhone width from 375 to 440pt, and asserts:
  - the amount field, all 3 segmented controls, Insert and Close are fully inside the visible area
  - the content needs no scrolling
  - the buttons are ≥44pt and the "Convert" title is still present
  - a short 80pt band can still scroll to every control
  - Insert still computes through the delegate (10 cm → in)
- To make this possible, `ConversionView.swift` is now also compiled into the **NumPad app target**: the Keyboard
  extension has no unit-test target. The class goes unused in the app.
- **RED:** against the original view, 40 assertion failures (e.g. "content 294.3 > 126.5", "Close button at y=250
  clipped outside visible area (…126.0)").
- **GREEN:** 6/6 pass after the fix.

## Commands and results
Simulator: dedicated `key-opus-converter iPhone 17 Pro` (30ADAF59-…, iOS 27.0 runtime). I created and booted it myself;
no other simulators were touched. DerivedData: `/tmp/key-opus/converter-fix-dd`.
The only installed simulator runtime is iOS 27.0, and Xcode 26.6 can't target it. Because of that, the test runs used
`DEVELOPER_DIR=/Volumes/DevVault/Apps/Xcode-beta.app/Contents/Developer` (Xcode 27.0 beta), the same toolchain the other key-opus jobs use.

```
xcodebuild test -workspace NumPad.xcworkspace -scheme NumPad \
  -destination 'platform=iOS Simulator,id=30ADAF59-13AF-46FF-98DB-BE132903BCE0' \
  -derivedDataPath /tmp/key-opus/converter-fix-dd -only-testing:NumPadTests
```
- Full unit suite (NumPadTests): **314 tests, 0 failures**. Re-run after the final edit, also 314/0.
- `-only-testing:NumPadUITests/ScreenshotCaptureTests/testSlot04_conversion` (real keyboard: Math pack, long-press "="): **passed**.
  I checked the screenshot visually: at the default height the title, Amount, Insert, Close, category and From → To are all visible, with the key grid below.
- `-only-testing:NumPadUITests/SmokeTests`: **passed** (1/1).
- `xcodebuild build -scheme Keyboard` (Xcode 27 beta, simulator): **BUILD SUCCEEDED**.
- Release toolchain check: `xcodebuild build -scheme NumPad -destination 'generic/platform=iOS Simulator'` with
  **Xcode 26.6** (builds the app and the Keyboard extension): **BUILD SUCCEEDED**.
- `pod install` was run in the worktree. Pods/ is gitignored and the project was not modified by it.

## Open risks / notes
- Only checked on the simulator, not on a physical iPhone.
- The full E2EMatrix UI suite was not run (it's long). I ran the conversion UI test and the Smoke UI test.
- Narrowest supported width is 375pt: the From/To controls get about 150pt each for 6 units. The tests pass there,
  but on device the labels are tight.
- At larger text sizes the fonts don't scale (fixed sizes, same as before), so Dynamic Type isn't affected.
  Landscape/short bands still rely on scrolling, which is unchanged in kind.
- The Ruby `xcodeproj` save re-sorted a few existing WhatsNew entries in `project.pbxproj`. Those lines only moved; nothing was added or removed.
- `TaxTipView` uses the same tall-stack-in-50%-band pattern and may clip in the same way. It is out of scope and was not changed.
