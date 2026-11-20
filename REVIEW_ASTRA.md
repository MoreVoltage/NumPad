# Independent review of NumPad PR #15

**Verdict — request-changes.** The three-row layout fixes vertical clipping at default portrait height, but on an iPhone SE two distinct length units render as identical ellipses. This affects the default category on opening the converter.

## Findings in severity order

1. **High — “cm” and “km” disappear on both selectors at SE width.** In `Keyboard/Views/ConversionView.swift:107`, two equal-width segmented controls share one row. At 375pt, the overlay has 331pt inside its margins and each selector gets 150pt for six units. Rendering the real view on the requested simulator produced **“…  in  m  ft  …  mi”** twice. Even the selected source unit is an ellipsis. The base layout gave each selector the full row. A 360pt iPad side panel also measured only 17pt for these labels, below their 19pt and 18⅓pt intrinsic widths. Use a more compact unit picker that displays both selected unit names and exposes all choices, or adapt the row arrangement to available width. Verify all six names at 375pt and in the side panel.
2. **Medium — the direction indicator can describe the inverse operation in RTL.** At `Keyboard/Views/ConversionView.swift:101`, the literal right arrow sits between From and To in a horizontal stack. The stack follows reading direction, putting From on the right in RTL, while the arrow still points right. The delegate computes From → To in either layout. Use a direction-aware arrow and verify a non-symmetric conversion in RTL.
3. **Low — the short-band regression test can pass with inaccessible unit selectors.** At `NumPadTests/ConversionViewLayoutTests.swift:117`, it checks only the header buttons, silently skips missing buttons, and never moves the viewport. Review commit `0fd2803b` adds a 667pt landscape case that checks both unit selector centers begin below the viewport, scrolls to the bottom, and hit-tests each one. A diagnostic assertion also found the last 1pt of selector bounds extends below the viewport at rest. Both centers remain tappable.

## What the tests establish

The PR's portrait tests lay out the actual view and check each control's outer frame and total scroll height at eight widths from 375 to 440pt. These assertions distinguish the old layout: the two 44pt actions plus six 8pt gaps alone consumed 136pt, before accounting for the other five rows and scroll insets. They establish vertical fit at the modeled 150pt band. A segmented control with six truncated labels still has a valid frame. The conversion spy also calls `apply()` directly, bypassing the Insert button, keyboard routing and host document.

On the iPhone 17 runtime, the 402pt and 440pt measurements gave “cm” and “km” their intrinsic widths. Landscape has more horizontal room and needs vertical scrolling after the keyboard height clamp. Full-width iPad still uses a fixed 360pt trailing panel whenever the keyboard is at least 700pt wide. A floating iPad can be narrower again. SE, landscape and iPad measurements model the container on the phone simulator. Only the phone ran the test bundles.

Dynamic Type remains an accessibility limitation. The title uses a fixed 16pt font and the view supplies no scaling or adaptive layout for accessibility sizes. The header reserves required horizontal space for the title and both buttons and lets the amount field absorb compression. Large accessibility sizes, locked or localized category titles, and live iPad rotation remain unverified. Calculation, entitlement checks and delegate routing are unchanged in the reviewed diff.

## Revision and test record

Reviewed `478430f5..ef949a0d` on `key/astra-review-pr15`. The only review code change is the landscape test in `0fd2803b`. The subsequent local commit contains this report. Xcode 26.6, iPhone 17, iOS 27.0, UDID `2ECE1D53-EC59-4A8E-98CD-03EC0EE19B43`. Ran `pod install` in this worktree.

The temporary rendering probe captured the SE-width overlay at default text size. Its PNG is available locally at `/tmp/key-opus/astra-pr15-dd/SE-band.png`. The probe was removed before the final run.

Commands (zsh, from this worktree):

```zsh
ddir=/tmp/key-opus/astra-pr15-dd
args=(-workspace NumPad.xcworkspace -scheme NumPad
      -destination 'platform=iOS Simulator,id=2ECE1D53-EC59-4A8E-98CD-03EC0EE19B43'
      -derivedDataPath "$ddir" -parallel-testing-enabled NO)
ui=NumPadUITests/ScreenshotCaptureTests/testSlot04_conversion
xcodebuild test "${args[@]}" -only-testing:NumPadTests -only-testing:"$ui" -resultBundlePath "$ddir/review.xcresult"
xcodebuild test "${args[@]}" -only-testing:NumPadTests -resultBundlePath "$ddir/final-unit.xcresult"
xcodebuild test-without-building "${args[@]}" -only-testing:"$ui" -resultBundlePath "$ddir/final-ui.xcresult"
```

- Initial combined run — all original unit cases passed. The diagnostic full-frame landscape check failed twice on the 1pt bottom edge described above. The UI runner stalled during launch and the combined invocation was interrupted. The committed landscape test checks the reachability of the selectors.
- Unit outcome — **314/314 PR-head unit tests passed** in the combined run. Of the two review-only cases, the rendering probe passed and the first version of the landscape case failed its full-frame assertion. The committed revision compiled. Its standalone run stalled for over six minutes installing the test host and was interrupted before XCTest started, so it has no final runtime pass.
- Converter UI outcome — **blocked before execution**. The standalone retry exited 70 because Xcode could no longer find the named simulator destination. No converter UI pass or device screenshot was obtained. Even on a healthy destination, this screenshot test can return successfully if NumPad never becomes active. When it does reach the converter, it asserts only that “Convert” exists. Actual unit selection, insertion into the host field, and dismissal remain unverified end to end.
