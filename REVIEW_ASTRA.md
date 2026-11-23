# Independent review of PR #17

**Verdict — request changes.** The iPhone starts on classic Home. An ordinary production receipt closes the extension’s letters page, even for Pro. The distribution check and the companion app’s separate Home gate leave two holes in the Debug/TestFlight-only claim. The eight products offered match live, although restore compatibility and one purchase path differ.

Reviewed on `key/astra-review-pr17` at `f79188f3`. The hardening base is `988aaf54`. Live 2.1.1 is `478430f5`. The four intervening PR commits are `12c215dd` (page gate), `c3c1cc48` (Home rows and tests), `983bdea4` (first review), and `f79188f3` (author’s result). This review changes only this report.

## Findings, highest severity first

1. **High — A retained beta preference exposes NumPad Type and tap calibration on retail Home.** The beta Store writes `fullKeyboardEnabled` to the shared app group. Home combines that value with the remote flag (default on). It never checks the distribution channel, and selection opens setup without another guard. A tester who enabled the switch and updates to retail with the preference intact can open **Home → NumPad Type → Calibrate typing**. The Release simulator reproduced the row with a receipt URL ending in `receipt`: the keyboard section grew from eight rows to nine, with “NumPad Type” last. The calibration controller embeds the real QWERTY view. This affects the companion app even for a non-Pro user. The extension has its own gate. Check the channel when consuming the stored preference, and cover the beta-to-retail upgrade case. Evidence in `NumPad/Libraries/SharedExtensions.swift:799,945`, `NumPad/Controllers/HomeViewController.swift:18,230`, `NumPad/Controllers/QwertySetupViewController.swift:248`, and `NumPad/Controllers/QwertyCalibrationViewController.swift:6`.

2. **High — The Release predicate accepts any receipt URL ending in `sandboxReceipt` as TestFlight.** Apple also reviews App Store submissions in the sandbox. If review supplies that basename in the app, the experimental Store switches appear. If the extension sees it, an entitled reviewer can reach the letters page with the remote switch at its default. App Review’s purchase environment is documented. The basename returned to either process during review was not observed here. Conversely, a missing URL closes the gate for a legitimate tester. The extension queries its own `Bundle.main`, with no resolution of the containing app or evidence that both processes receive the same URL. Require a positive distribution signal for a release binary and fail closed when it cannot be obtained. Apple exposes distinct App Store and TestFlight cases in `AppDistributor` from iOS 17.4. The project also supports iOS 16. Evidence in `NumPad/Libraries/SharedExtensions.swift:819,961`. [Apple on sandbox and App Review](https://developer.apple.com/documentation/storekit/validating-receipts-with-the-app-store) · [Receipt URL availability](https://developer.apple.com/documentation/foundation/bundle/appstorereceipturl) · [Apple’s distribution-source API](https://developer.apple.com/documentation/marketplacekit/appdistributor).

3. **High — A kiosk timeout can crash the numpad on the next tap.** The cell passes its item and position. The tap handler discards the item, calls `recordKioskActivity()`, then indexes the current grid at the old position. That call can synchronously restore the default pack and rebuild a five-row grid as four rows. A bottom-row tap after expiry but before the five-second timer fires can index past the end. Other coordinates can type the wrong key. Consume the tap if the reset replaced the layout. This is a source finding on the ordinary numpad. Evidence in `Keyboard/KeyboardViewController.swift:670,724,1026,1039,1071` and `Keyboard/Libraries/Item.swift:84`.

4. **Medium — A synced Writing setup can roll back unrelated iCloud changes.** For a Pro user with sync enabled, a changed remote profile set with Writing active projects to the numpad on retail. The new channel restriction produces `.qwertyPageLocked`. The sync handler rejects any fallback and rolls back the entire pull, including snippets and custom keys. A later background push can overwrite newer cloud values with older local ones. Preserve the portable data and authored setup while applying the locally usable page. The existing fallback test explicitly expects whole-pull rollback. Evidence in `NumPad/Libraries/Profiles/KeyboardProfileApplier.swift:277`, `CloudSync+Profiles.swift:100`, `NumPad/Libraries/SharedExtensions.swift:1519,1571,1586`, and `NumPadTests/CloudSyncProfilesTests.swift:204`.

5. **Medium — A custom key labeled ABC stops inserting its text.** ABC is a valid three-character custom pack key. The new handler tests the displayed title before the literal/token insertion path. On retail, a tap tries to switch pages, stays on the numpad and inserts nothing. VoiceOver also announces “Letters.” Give the actual switch a distinct item role. Evidence in `NumPad/Libraries/SharedExtensions.swift:1347,1792` and `Keyboard/KeyboardViewController.swift:638,766,1148,1187`.

6. **Medium — Buying or restoring Pro from Typing & Behavior can leave iCloud Sync visibly locked.** Live’s locked Sync row began a Pro purchase directly. The new row pushes the Store. The Store refreshes on entitlement changes, but its parent only configures the Sync cell when the table asks for it. On return, a still-visible locked cell can retain its lock icon while its selection handler sees Pro and does nothing. Refresh Sync on return or entitlement change. Evidence in live `NumPad/Controllers/StoreViewController.swift:543`, current `NumPad/Controllers/TypingBehaviorViewController.swift:60,91`, and `NumPad/Controllers/Base/TableViewController.swift:11`.

7. **Medium — The scheme contains UI tests that fail for the intended phone shell and Store copy.** A Studio test launches the ordinary app and looks for `studio.keyboard.status` at the root. A Store test finds the purchase button and fails on “One-time purchase. No subscription, ever.” Live’s assertion and the current hero both use “Pro unlocks every pack and theme.” The screenshot test repeats the stale assertion. Restore the Store expectation and exercise Studio through a supported entry point on the appropriate device. Both targeted failures were observed on the specified phone. Evidence in `NumPadUITests/KeyboardStudioUITests.swift:9`, `NumPadUITests/E2EMatrixTests.swift:135`, `NumPadUITests/ScreenshotCaptureTests.swift:74`, and `NumPad/Controllers/StoreViewController+Hero.swift:95`.

## Release checks

| Check | Result |
| --- | --- |
| Keyboard page | The scheme archives Release. Only Debug defines `DEBUG`. Otherwise the classifier compares the receipt URL’s last component, without reading or validating the file. A normal `receipt`, nil, or any other name yields false. A matching basename yields true. Page availability also requires the remote switch and either Pro, grandfathering, or paywall-off. The ABC insertion, saved-page restore, page switch, kiosk reset, profile projection and Studio preview all check availability. A saved page alone cannot reopen QWERTY in the retail extension. The new “App Store” unit test injects `prereleaseBuild: false` and never exercises the classifier. See `Keyboard/KeyboardViewController.swift:1074,1148,1175,1187` and `NumPadTests/QwertyGatingTests.swift:41`. |
| Phone root | Main’s initial navigation controller hosts `ViewController`. Only the pad idiom installs the Studio workspace. The phone embeds storyboard `HomeViewController` and the demo text field. The Studio phone factory has no production caller. Saved setups can push a Studio detail from Home. Typing & Behavior is reachable with the rollout switch off. See `NumPad/SceneDelegate.swift:22`, `NumPad/Controllers/Base/ViewController.swift:48`, and `NumPad/Libraries/Settings/HomeSettingsModel.swift:70`. |
| Products and subscriptions | Both revisions use the identical `NumPad/Products.storekit` blob, `187ae8ab`. Two lifetime Pro IDs (`numpad.pro.lifetime` and `numpad.pro.lifetime.earlybird`) and six `numpad.pack.*` IDs (finance, symbols, programmer, datetime, units, cooking) make up the complete fetch list. All eight are non-consumables. Both subscription arrays are empty. Fixture prices are 11.99, 5.99 and 1.99 respectively. The app and extension sources contain no subscription product IDs. See `NumPad/Libraries/SharedExtensions.swift:351` and `NumPad/Libraries/StoreManager.swift:93`. |
| Monetization vs live | The offered products’ purchase, verified entitlement refresh, revocation, production grandfathering, and existing pack/theme lock rules match live. Live additionally honored a verified transaction with prefix `numpad.pro.sub.` or its cached active flag. The PR removes that compatibility and the restore analytics field. A subscriber, if one ever existed, would lose that path to Pro. Neither revision offers one of those products. Storefront prices and historical transactions cannot be established from Git. The Sync flow above and Home’s fallback price text also differ. See `NumPad/Libraries/StoreManager.swift:165,181,231,332` and `NumPad/Libraries/SharedExtensions.swift:430`. |
| Glide | Off by default. The first review missed a second setter in the ordinary beta Store. Its “Glide Typing (Experimental)” switch writes the local flag without the private-swipe build condition. Reading it checks distribution, and activation also needs the mirrored Glide switch. The private swipe calibration controller itself is compile-gated. A misclassified Release process can therefore expose the control. Verified from source with Glide left off. See `NumPad/Libraries/SharedExtensions.swift:844,902,949` and `NumPad/Controllers/QwertySwipeCalibrationViewController.swift:1`. |

**Other open risks.** The version is 2.1.1 (16) versus live 2.1.1 (15). The removed What’s New flow leaves existing notification links without their destination. The phone’s saved setups and document importer are additional retail surfaces. Fifty localized fastlane release-note files differ from live, including an English announcement for 2.0. The keyboard also decodes the full saved-profile array on each ordinary tap to determine kiosk status once migration gives the device an active profile. Timing on a device with many saved setups remains unmeasured. See `fastlane/metadata/en-US/release_notes.txt:1` and `NumPad/Libraries/Kiosk/KioskPolicy.swift:87`.

## Simulator evidence

Used Xcode 26.6 and only the existing iPhone 17 Pro on iOS 26.5, UDID `8AB96E28-A16D-4983-A0B9-F2A6CBE85387`. All commands ran serially from this worktree with the existing locked Pods.

```sh
dd=/tmp/key-opus/astra-review-pr17-dd
common=(-workspace NumPad.xcworkspace -scheme NumPad
        -destination 'id=8AB96E28-A16D-4983-A0B9-F2A6CBE85387'
        -parallel-testing-enabled NO -derivedDataPath "$dd")

xcodebuild test "${common[@]}" -configuration Debug -resultBundlePath "$dd/review.xcresult" \
  -only-testing:NumPadTests -only-testing:NumPadUITests/SmokeTests \
  -only-testing:NumPadUITests/E2EMatrixTests/test02_home \
  -only-testing:NumPadUITests/E2EMatrixTests/test03_store CODE_SIGNING_ALLOWED=NO

xcodebuild test "${common[@]}" -configuration Debug -collect-test-diagnostics never \
  -resultBundlePath "$dd/studio-test.xcresult" \
  -only-testing:NumPadUITests/KeyboardStudioUITests/test_readyReadinessHeroHasNoRepairAction \
  CODE_SIGNING_ALLOWED=NO

xcodebuild build "${common[@]}" -configuration Release CODE_SIGNING_ALLOWED=NO
```

| Run | Result |
| --- | --- |
| Full unit target | **Pass.** 1,006 passed, 3 opt-in benchmark skips, 0 failed (1,009 total). Includes real iPhone storyboard root, Home navigation, tap calibration, QWERTY gate, profiles and product checks. |
| Launch, Home, Store UI | **2 passed, 1 failed.** Launch and classic Home passed. Store failed on its reassurance string. First command overall failed, with 1,008 passed, 3 skipped and 1 failed across both targets. |
| Studio readiness UI | **1 failed.** The Studio root identifier was absent on classic Home. |
| Release app and extension build | **Pass.** Xcode built the companion and embedded `Keyboard.appex` for the same destination. |
| Release Home preference check | **Reproduced finding 1.** LLDB read the launched app’s actual receipt URL and root controller. With a `receipt` basename and the remote switch on, the last keyboard row was “Custom Keyboard” (8 rows) with the local switch off and “NumPad Type” (9 rows) with it on. The probe restored both previous preference values and detached. |

The Release check used the following commands. The LLDB command file and its output are in the same DerivedData directory as the build and XCTest results.

```sh
phone=8AB96E28-A16D-4983-A0B9-F2A6CBE85387
xcrun simctl bootstatus "$phone" -b
xcrun simctl install "$phone" "$dd/Build/Products/Release-iphonesimulator/NumPad.app"
xcrun simctl launch "$phone" com.morevoltage.NumPad
# Use the PID printed by simctl launch (99950 for this run).
xcrun lldb --batch --attach-pid 99950 --source "$dd/receipt-home.lldb"
```

The receipt observation applies to the Release simulator’s companion process. Retail, TestFlight and App Review receipt behavior in a distributed keyboard extension remains unverified. UI coverage was limited to the named cases on the requested phone.

Cleanup passed. `xcrun simctl shutdown 8AB96E28-A16D-4983-A0B9-F2A6CBE85387` completed, and CoreSimulator reported the device as `Shutdown`.
