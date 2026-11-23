# Independent review of NumPad PR #17

**Verdict — request changes.** The classic iPhone Home and the eight-product catalog check out. The extension closes its letters page for a normal retail receipt, including for Pro. The companion app still exposes NumPad Type and calibration when a beta preference survives an upgrade. I also found that syncing an unrelated saved setup can overwrite a user’s current keyboard settings.

Reviewed on 2026-11-23. Live is `478430f5` (2.1.1 build 15). The hybrid Home and calibration base is `988aaf54`. PR commits `12c215dd` and `c3c1cc48` change the page gate and Home rows respectively. `983bdea4` and the PR head `f79188f3` record the author’s review. This worktree started at `d720d5f1`, which added only the earlier Astra report on top of the PR. The product under test is therefore exactly the PR head, 2.1.1 build 16.

## Findings by severity

1. **High — Retail Home can expose the QWERTY setup and calibration.** The beta Store persists `fullKeyboardEnabled` in the app group. Home reads that bit and the remote switch, whose default is on. Neither row selection nor calibration checks the channel or Pro. On the Release simulator with a receipt URL ending in `receipt`, changing just the stored local bit changed the keyboard section from eight rows ending in “Custom Keyboard” to nine ending in “NumPad Type.” The probe restored both original preferences. Use the distribution check at the Home entry point and cover upgrades with retained preferences. [Home visibility](NumPad/Libraries/SharedExtensions.swift#L799) · [Home selection](NumPad/Controllers/HomeViewController.swift#L230) · [Calibration presentation](NumPad/Controllers/QwertySetupViewController.swift#L248)

2. **High — The Release detector treats a sandbox receipt filename as proof of TestFlight.** The only test is `Bundle.main.appStoreReceiptURL?.lastPathComponent == "sandboxReceipt"`. Sandbox purchases also occur in development-signed builds and during App Review. If review exposes that basename to an entitled extension, it gets the ABC key with the default remote setting. A missing URL closes the gate even for a tester. Each process checks its own main bundle, and the implementation does not establish that the app and extension see the same URL. Apple documents the sandbox environments, but does not promise a particular extension receipt filename in App Review. Use an affirmative distribution signal and keep unknown channels closed. Apple distinguishes App Store from TestFlight in `AppDistributor` on iOS 17.4 and later. This project also supports iOS 16. [Classifier](NumPad/Libraries/SharedExtensions.swift#L961) · [Apple on sandbox testing](https://developer.apple.com/documentation/storekit/testing-in-app-purchases-with-sandbox) · [App Review receipts](https://developer.apple.com/documentation/storekit/validating-receipts-with-the-app-store) · [Receipt availability](https://developer.apple.com/documentation/foundation/bundle/appstorereceipturl) · [Distribution source](https://developer.apple.com/documentation/marketplacekit/appdistributor)

3. **High — A successful iCloud pull can undo newer Home settings.** On a Pro installation with sync on, any change to the saved-profile array reapplies the whole active profile, even when that profile and its ID are unchanged. A simulator probe ran the real migration, changed the live theme from white to teal and turned haptics off. Adding one inactive Calculator copy to the incoming list and running the production post-pull handler returned success. The active ID stayed the same, but the theme reverted to white and haptics turned on. Haptics is not even a separately synced key. Compare the incoming active configuration before applying it. Merge list-only changes without rewriting the keyboard. [Pull decision](NumPad/Libraries/Profiles/CloudSync+Profiles.swift#L58) · [Profile application](NumPad/Libraries/Profiles/CloudSync+Profiles.swift#L95) · [Settings written](NumPad/Libraries/Profiles/KeyboardProfileApplier.swift#L297)

4. **High — A kiosk timeout can crash the ordinary numpad on the next tap.** A tap records activity first, which can synchronously expire the session, reset the pack and rebuild the grid. The handler then indexes the new grid using the tapped cell’s old position. Switching from a five-row pack to the four-row default leaves the previous bottom row out of range. Other coordinates can invoke the wrong key. Consume the tap when the timeout resets the layout. This finding comes from the event order in source. [Tap handler](Keyboard/KeyboardViewController.swift#L724) · [Timeout and reset](Keyboard/KeyboardViewController.swift#L1026) · [Grid rebuild](Keyboard/KeyboardViewController.swift#L1080)

5. **Medium — “Already matches this setup” can conceal a clipboard-history change.** With clipboard history disabled and all other settings matching “Everyday numbers,” the actual preview returned that message. Applying the setup set `clipboardHistoryEnabled` to true. On a keyboard with Full Access, opening clipboard history can then retain the current pasteboard text. The probe used isolated defaults and never read a pasteboard. Include clipboard-history changes in the preview before the user applies a setup. [Preview comparison](NumPad/Libraries/Studio/StudioSavedSetupPresentation.swift#L78) · [Setting written](NumPad/Libraries/Profiles/KeyboardProfileApplier.swift#L309) · [Clipboard capture](Keyboard/KeyboardViewController.swift#L1288)

6. **Medium — Managed Writing profiles miss a channel transition.** The cache key for managed configuration includes entitlements and the remote switch. The new prerelease predicate also changes the applied page, but is absent from that key. When a managed beta installation becomes retail with the same configuration and entitlements, the coordinator can return `.unchanged` with `keyboardPage = qwerty` still stored. The retail extension independently blocks the page. In the reverse direction, a tester can retain the numpad fallback. Include the channel decision in reconciliation and use the same sampled value when applying. [Managed cache](NumPad/Libraries/Profiles/ManagedProfileCoordinator.swift#L83) · [Cached-state comparison](NumPad/Libraries/Profiles/ManagedProfileCoordinator.swift#L162) · [Page projection](NumPad/Libraries/Profiles/KeyboardProfileApplier.swift#L277)

7. **Medium — A rejected Writing profile can also discard unrelated iCloud changes.** On retail, a synced active Writing setup projects to the numpad. The pull rejects any fallback and restores the whole prior snapshot, including snippets and custom keys. A later background push can send those older values back to iCloud. This is a separate failure path from finding 3. Keep portable content and the authored setup when a local page is unavailable. [Fallback rejection and rollback](NumPad/Libraries/Profiles/CloudSync+Profiles.swift#L100) · [Background push](NumPad/Libraries/SharedExtensions.swift#L1570)

8. **Medium — A custom key labeled ABC loses its text action.** ABC is a valid three-character custom key. The new handler matches the display title before the literal insertion path. On retail, tapping it attempts a blocked page switch and inserts nothing. VoiceOver also calls it “Letters.” Give the page switch its own item role. [Accessibility](Keyboard/KeyboardViewController.swift#L638) · [Tap dispatch](Keyboard/KeyboardViewController.swift#L766) · [Generated switch](Keyboard/KeyboardViewController.swift#L1147)

9. **Medium — Returning from a Pro purchase can leave iCloud Sync visibly locked.** Live’s locked Sync row started a purchase directly. Typing & Behavior now pushes the Store. The Store observes entitlement changes, but Typing & Behavior updates the Sync cell only when asked to build it. A still-visible locked cell can survive the return, and its tap then does nothing because the user owns Pro. Refresh that row when the screen reappears or entitlements change. [Sync cell and selection](NumPad/Controllers/TypingBehaviorViewController.swift#L60) · [Store observer](NumPad/Controllers/StoreViewController.swift#L56)

10. **Medium — Two scheme UI tests fail on the intended phone experience.** The Studio readiness test expects a Studio identifier at the root. The Store test reaches the purchase button and then expects “One-time purchase. No subscription, ever.” The hero still uses the live copy, “Pro unlocks every pack and theme.” Run the Studio assertion through a supported Studio route and update the stale Store and screenshot expectations. [Studio test](NumPadUITests/KeyboardStudioUITests.swift#L9) · [Store test](NumPadUITests/E2EMatrixTests.swift#L135) · [Screenshot test](NumPadUITests/ScreenshotCaptureTests.swift#L74) · [Store hero](NumPad/Controllers/StoreViewController+Hero.swift#L95)

## Release checks

| Question | Result |
| --- | --- |
| What does the page gate cover? | The archive uses Release. Only Debug defines `DEBUG`. Release accepts exactly `sandboxReceipt`. A `receipt` basename, nil or another name returns false. An accepted channel still requires remote enablement and Pro, grandfathering or a disabled paywall. The keyboard checks availability when adding ABC, restoring a persisted page, switching pages and resetting a kiosk. Profile application and Studio preview consult the gate too. The PR’s “App Store” unit test injects `prereleaseBuild: false` and skips the detector. The Release extension still contains the QWERTY host and its lexicon. [Switch and restore](Keyboard/KeyboardViewController.swift#L1147) · [PR test](NumPadTests/QwertyGatingTests.swift#L41) |
| Is classic Home the iPhone root? | Yes. The storyboard navigation controller hosts the coordinator. It embeds `HomeViewController` and the demo field on iPhone. Studio is the iPad root. The phone Studio factory has only test callers. The storyboard unit test, Home UI test and Release runtime inspection agree. Saved setups opens a Studio detail from Home. [Scene startup](NumPad/SceneDelegate.swift#L18) · [Idiom branch](NumPad/Controllers/Base/ViewController.swift#L48) |
| Are there subscription product IDs? | The app, extension and purchase catalog contain none. Both revisions have the identical `Products.storekit` Git blob (`187ae8ab`). Its eight products are non-consumables, with empty subscription groups and non-renewing subscriptions. The fetched IDs are lifetime Pro, early-bird lifetime Pro, and the Finance, Symbols, Programmer, Date/Time, Units and Cooking packs. Fixture prices are 11.99, 5.99 and 1.99 per pack. [Product IDs](NumPad/Libraries/SharedExtensions.swift#L351) · [StoreKit configuration](NumPad/Products.storekit) |
| Is monetization identical to live? | The offered products, existing pack/theme locks, verified purchases, revocations and production grandfathering match. Restore compatibility differs. Live honored an active `numpad.pro.sub.` transaction prefix and a cached subscription entitlement. PR #17 removes both and the restore analytics field. Git establishes which products were offered. Historical transactions and current storefront pricing remain unverified. The Sync purchase route in finding 9 and Home’s unloaded-price text also changed. [Restore and entitlement refresh](NumPad/Libraries/StoreManager.swift#L156) · [Effective Pro entitlement](NumPad/Libraries/SharedExtensions.swift#L431) |
| Does Glide stay off? | Its local flag defaults off and its reader uses the same channel check. The ordinary beta Store has a “Glide Typing (Experimental)” switch that writes it, independent of the private swipe calibration controller. The remote default is on. The author’s statement that only the private build can set the flag is incorrect. Glide stayed off during this review. [Flag and beta Store setter](NumPad/Libraries/SharedExtensions.swift#L949) · [Effective flag](NumPad/Libraries/SharedExtensions.swift#L844) |

## Simulator evidence

All runs used Xcode 26.6 (17F113), the existing workspace Pods, and only iPhone 17 Pro on iOS 26.5, UDID `8AB96E28-A16D-4983-A0B9-F2A6CBE85387`. The following commands ran serially. Test-only compiler overlays and their source files live in this review’s DerivedData. They leave the checkout’s product and test sources intact.

```zsh
dd=/tmp/key-opus/astra-pr17-review-dd
phone=8AB96E28-A16D-4983-A0B9-F2A6CBE85387
common=(-workspace NumPad.xcworkspace -scheme NumPad
        -destination 'id=8AB96E28-A16D-4983-A0B9-F2A6CBE85387'
        -parallel-testing-enabled NO -derivedDataPath "$dd" CODE_SIGNING_ALLOWED=NO)
xcrun simctl bootstatus "$phone" -b

xcodebuild test "${common[@]}" -configuration Debug -collect-test-diagnostics never \
  -resultBundlePath "$dd/phone.xcresult" -only-testing:NumPadTests \
  -only-testing:NumPadUITests/SmokeTests -only-testing:NumPadUITests/E2EMatrixTests/test02_home \
  -only-testing:NumPadUITests/E2EMatrixTests/test03_store \
  -only-testing:NumPadUITests/KeyboardStudioUITests/test_readyReadinessHeroHasNoRepairAction
xcodebuild build "${common[@]}" -configuration Release

xcodebuild test "${common[@]}" -configuration Debug -resultBundlePath "$dd/profile-probes.xcresult" \
  -only-testing:NumPadTests/AstraReviewProbeTests \
  'OTHER_SWIFT_FLAGS=$(inherited) -vfsoverlay /tmp/key-opus/astra-pr17-review-dd/review-overlay.json'
xcodebuild test "${common[@]}" -configuration Debug -resultBundlePath "$dd/beta-seed.xcresult" \
  -only-testing:NumPadTests/AstraBetaSeedTest \
  'OTHER_SWIFT_FLAGS=$(inherited) -vfsoverlay /tmp/key-opus/astra-pr17-review-dd/beta-overlay.json'
xcodebuild test "${common[@]}" -configuration Release -resultBundlePath "$dd/release-probes.xcresult" \
  -only-testing:NumPadTests/AstraReleaseGateTests ENABLE_TESTABILITY=YES \
  'OTHER_SWIFT_FLAGS=$(inherited) -vfsoverlay /tmp/key-opus/astra-pr17-review-dd/release-overlay.json'
```

| Run | Outcome |
| --- | --- |
| Unmodified Debug suite and four phone UI cases | **Failed overall.** Of 1,009 unit cases, 1,006 passed and three opt-in benchmarks skipped. Launch and classic Home UI passed. Store and Studio readiness failed as described in finding 10. Across both targets, 1,008 passed, three skipped and two failed. |
| Ordinary Release app and extension build | **Passed.** The build produced the companion app and embedded `Keyboard.appex`. |
| Release Home inspection | **Reproduced finding 1.** Installed the ordinary Release app with `xcrun simctl install`, launched it with `xcrun simctl launch`, and ran `xcrun lldb --batch --attach-pid "$app_pid" --source "$dd/retained-home.lldb"`. The transcript is `retained-home.log` in DerivedData. |
| Isolated Debug profile probes | **Two passed.** Both assertions describe observed defects. One checked the clipboard preview against the actual write. The other checked post-pull settings after adding an inactive profile. |
| Managed Writing fixture in Debug | **One passed.** The real coordinator applied Writing as QWERTY in an isolated defaults suite. The probe captured its synthetic persisted state for the Release test. |
| Focused Release tests | **Two passed.** With a `receipt` URL, an owned Pro entitlement, both switches on and a retained QWERTY page, the companion reported page availability false, projected Writing to the numpad and omitted letters from its preview. Home visibility was still true. The second test loaded the Debug fixture into a new isolated suite. A fresh projection required the numpad, but managed reconciliation returned `.unchanged` and left QWERTY stored, reproducing finding 6. These tests enabled internal symbol access in Release. The ordinary Release build and Home inspection above used the project settings. |

Cleanup passed. `xcrun simctl shutdown 8AB96E28-A16D-4983-A0B9-F2A6CBE85387` completed, and CoreSimulator reported `Shutdown`.

## Open release risks

Distributed TestFlight, retail and App Review receipts in the keyboard process remain unverified. The Release simulator exercised the companion process and the code shared with the extension. The actual filename supplied to a distributed extension remains the decisive input for its ABC key.

The marketing version is still the live 2.1.1. The What’s New flow and its notification destination were removed, and 50 localized release-note files differ from live, including an English announcement for 2.0. Saved setups and document import are new retail surfaces. Kiosk policy lookup also decodes the saved-profile list per ordinary key tap once migration supplies an active profile. Large-profile performance on hardware remains unmeasured.
