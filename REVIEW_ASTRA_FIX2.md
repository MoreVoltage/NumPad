# Independent re-review of NumPad PR #18

**Verdict — approve.** Reviewed `26c5c93b..103a3fa5`, including fix `c0f67aaa`. The fix closes the reported destructive-tap window between a known edit and the pending reevaluation.

## Findings in severity order

1. **High · Resolved for the reported immediate tap.** Both keyboard edits and reported host changes enter `handleChange` in `NumPad/Libraries/MathPreview.swift`, which clears `isActionable` before reading context. While the refresh is pending, `decisionForActivation` returns nil before comparing the stale suffix or touching the timer. The guard at `Keyboard/KeyboardViewController.swift:1228` then exits before the first deletion. Once a refresh presents a decision, activation still checks eligibility, selection and equality with the decision derived at tap time.
2. **Medium · Interrupted hide remains resolved.** Showing the chip during a fade-out advances the visibility generation. The old completion checks its token before hiding the view. The visibility test delivers that completion and checks the resulting visibility and alpha.
3. **Medium · Delayed context after a keyboard edit remains resolved.** An eligible own edit still queues a coalesced read when context is nil or ends in a decimal point. An unusable host callback preserves that work. The existing tests cover context catching up at fire time and persistent nil draining without a retry.
4. **Coverage · Controller notification remains resolved.** The ordinary key handler still defers its own-edit notification. The existing UI regression disables both host callback paths, waits after typing `12*`, then taps just `8` and checks for the chip labelled with `96`. I verified that wiring and test by inspection.

## Regression evidence

The first new test keeps the proxy reporting `A12*8` while backspace changes the backing document to `A12*`. Its tap helper applies any authorized deletion and insertion to that document, so the assertion checks the actual text and its unrelated prefix. The previous implementation would consume all four remaining characters and insert `96`. The test also checks that one refresh survives the tap. After the proxy catches up, it runs the queued callback and observes the chip hide, with the document still `A12*`.

The companion test combines a reported host change with an own edit. The immediate tap preserves `A12*5`, the queued refresh displays `60`, and a subsequent tap produces `A60`. The own edit also invalidates activation in this test. The host-only invalidation is independently evident in the shared change handler.

## Remaining risks

If the proxy still reports the old expression at the 120 ms refresh and at the subsequent tap, the refreshed decision can authorize deletion of unrelated text. The fix therefore bounds the immediate-tap guarantee by reevaluation. Taps dropped during that window give no feedback and may need repeating. Verification is simulator-only, with host lag modeled by the unit fixture. Actual device lag remains unmeasured.

## Independent verification

Ran the complete NumPadTests target once through ai-gate with parallel testing disabled and DerivedData at `/tmp/key-opus/p14-dd`. All 322 tests passed, including both new regression tests. The pool simulator was returned. Deployment-mode pod installation changed no tracked files.
