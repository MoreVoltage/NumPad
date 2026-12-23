# MOR-158 Grok result

Draft PR: https://github.com/MoreVoltage/NumPad/pull/6
Linear: https://linear.app/morevoltage/issue/MOR-158

## Tests

Command:

```
xcodebuild test \
  -workspace NumPad.xcworkspace \
  -scheme NumPad \
  -destination 'platform=iOS Simulator,id=37B2DC99-7B78-441D-9F09-220DA1D51CDD' \
  -only-testing:NumPadTests \
  -derivedDataPath /tmp/numpad-mor-158-dd \
  CODE_SIGNING_ALLOWED=NO
```

Destination: QA-iPhone17 (iOS 26.5). Unique derivedDataPath under `/tmp/numpad-mor-158-dd`. Did not use QA-Matrix-Bumble.

Result: **TEST SUCCEEDED** — 302 tests, 0 failures.

TDD: new tests first failed (missing types, then RC default still `true` and Early Bird first-run not gated on the flag). After the production change they passed, along with existing `EarlyBirdTests`, `ProductCatalogTests`, `NewBuyerUpsellTests`, and `DeepLinkRouterTests`.

## Files changed

- `NumPad/Libraries/SharedExtensions.swift` — `RemoteConfigDefaults.firstRunUpsellEnabled = false`; RC defaults + Keyboard stub both read it.
- `NumPad/Libraries/KeyboardEnablementTracker.swift` — `FirstRunUpsell.shouldPresent` master-switches both first-run funnels on the RC flag.
- `NumPad/Controllers/Base/ViewController.swift` — both first-run presenters gated; `DeepLinkRouter.storePreviewSource` for lock-tap / pack-picker attribution.
- `NumPad/Controllers/StoreViewController+Hero.swift` — `StoreHero.ctaProductID` always lifetime Pro; hero copy extracted (key_lock / pack_picker stay context-aware). Hero CTA never buys Early Bird.
- `NumPadTests/NumPadTests.swift` — new tests for the default, the combined gate, hero SKU, and store-preview sources.

## Not changed

- Early Bird SKU kept in `ProductCatalog.allProductIDs`. Restore still grants Pro. Secondary Early Bird Store row for eligible users is untouched.
- Session-milestone upsell untouched.
- No App Store / TestFlight submit. No Treatment A PPO. No metadata edits.

## Blocker

None.
