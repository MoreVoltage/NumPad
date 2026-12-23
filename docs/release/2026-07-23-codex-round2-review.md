# Codex Round-2 Review — Usability, QWERTY, iPad, and Kiosk

**Reviewed branch:** `grok/usability-qwerty-ipad-kiosk`
**Reviewed range:** `bb24b82c..7f77d816`
**Final implementation commit:** `f87f5493`
**Verdict:** **CHANGES REQUIRED — NOT READY FOR APPLE REVIEW**

## What improved

Round 2 made meaningful progress:

- iPad now retains the shared `ViewController` launch/foreground lifecycle.
- QWERTY height no longer uses its already-constrained keyboard view as the height ceiling.
- Profile action sheets are correctly anchored on iPad.
- The targeted iPad profile/duplicate UI test now passes.
- Profile entitlement modeling covers à-la-carte packs.
- Profile migration no longer stamps success after a thrown save.
- Imported custom keyboard configurations receive structural validation.
- The dashboard now contains status, profile, fallback, Try It, readiness, and preview content.
- Kiosk policy types are compiled into the Keyboard target.
- The suggestion bar has three stable visual slots.
- Personal dictionary management and QWERTY long-press alternate insertion have production entry points.

These improvements do not resolve the remaining release blockers below.

## Verification performed

- Clean `NumPadTests` run:
  - **728 tests passed, 2 skipped, 0 failures**
  - `/Volumes/DevVault/Xcode/DerivedData/NumPad-CodexRound2/Logs/Test/Test-NumPad-2026.07.23_12-03-51--0700.xcresult`
- Targeted 13-inch iPad UI run:
  - `ProfileAndKioskTests.test_profilesBuiltInsVisibleActivateAndDuplicate`
  - **Passed**
  - `/Volumes/DevVault/Xcode/DerivedData/NumPad-CodexRound2/Logs/Test/Test-NumPad-2026.07.23_12-05-25--0700.xcresult`
- Live 13-inch iPad simulator review:
  - Dashboard screenshot: `/Users/jamespikover/.codex/visualizations/2026/07/23/019f8d55-02d0-7292-b644-1e7a52ddc104/grok-round2-ipad-dashboard.png`
  - URL-scheme confirmation screenshot: `/Users/jamespikover/.codex/visualizations/2026/07/23/019f8d55-02d0-7292-b644-1e7a52ddc104/grok-round2-ipad-deeplink.png`
- The confidence sweep test changed its committed Markdown result from 0.048 ms to 0.047 ms during the clean suite. That generated change was restored after verification.
- `Auto-Company/` was not read, modified, staged, or deleted.

## P1 — Release blockers

### 1. Production profile defaults still disagree with the actual keyboard defaults

`KeyboardProfile.Configuration.defaults` and `snapshotCurrent` use `grid: false`:

- `NumPad/Libraries/Profiles/KeyboardProfileFactory.swift:111`
- `NumPad/Libraries/Profiles/KeyboardProfileFactory.swift:167`

The typed production default is `true`:

- `NumPad/Libraries/Keyboard.swift:44-45`

On a fresh install, the active “My Current Setup” profile can therefore claim Grid is off while the live keyboard renders Grid on. Reactivating the profile changes behavior instead of preserving it. The new “exact defaults” test does not assert Grid.

**Required fix:** derive profile defaults and migration fallbacks from the typed production defaults, not another set of literals. Add a clean-default migration test that compares every persisted profile field with every live accessor.

### 2. Active-profile editing remains non-atomic

`ProfilesViewController` saves the edited profile before applying it:

- `NumPad/Controllers/ProfilesViewController.swift:254-279`

If application fails, the new profile blob remains stored while the keyboard retains its prior live settings. The editor callback cannot report failure, and the editor always pops after invoking it:

- `NumPad/Controllers/ProfileEditorViewController.swift:226-230`

This can leave the active profile definition and the live keyboard inconsistent, close the editor despite failure, and attempt to present an error from the controller underneath it.

**Required fix:** make editor save completion return a success/failure result. Prevalidate and apply/persist as one operation or restore the prior snapshot on any failure. Pop only on success.

### 3. CloudSync rollback is incomplete

CloudSync copies every cloud value into the app group before invoking the profile hook:

- `NumPad/Libraries/SharedExtensions.swift:1377-1390`

`CloudSyncProfiles` returns without rollback when the pulled active UUID has no matching profile:

- `NumPad/Libraries/Profiles/CloudSync+Profiles.swift:27-32`

When apply throws, it restores only the profile blob and active UUID:

- `NumPad/Libraries/Profiles/CloudSync+Profiles.swift:36-47`

Theme, height, custom layout, handedness, and other already-pulled settings remain changed. A missing active profile or corrupt profile blob can also remain installed because the early return never restores anything.

**Required fix:** snapshot every synced key before pull. Validate the complete pulled profile snapshot and active identity before committing any of it. On failure, restore every mirrored key and expose a diagnostic. Add missing-ID, corrupt-blob, invalid-custom-layout, locked-entitlement, and successful-pull tests.

### 4. Migration can overwrite corrupt profile data before preserving it

App launch invokes migration before any store load. Migration constructs and saves a replacement snapshot without first loading or preserving an existing profile blob:

- `NumPad/AppDelegate.swift:35-38`
- `NumPad/Libraries/Profiles/KeyboardProfileMigration.swift:26-40`

Corrupt-byte preservation currently occurs only inside `KeyboardProfileStore.load`, which migration never calls:

- `NumPad/Libraries/Profiles/KeyboardProfileStore.swift:21-68`

On migration failure, the code also writes an error string into the same key normally used for corrupt profile bytes.

**Required fix:** inspect and preserve existing bytes before migration writes anything. Use separate keys/types for corrupt bytes and human-readable diagnostics. Add an existing-corrupt-blob migration test.

### 5. Kiosk readiness does not require a Kiosk profile

Both the dashboard and provisioning controller treat any valid active profile as a successfully applying kiosk profile:

- `NumPad/Controllers/DashboardViewController.swift:64-90`
- `NumPad/Controllers/KioskProvisioningViewController.swift:30-56`

Neither requires a Kiosk profile or an active kiosk policy. Standard can therefore report Kiosk Ready once the three acknowledgment flags are set. The current screenshot demonstrates Kiosk Readiness being evaluated for “My Current Setup.”

**Required fix:** readiness must include and verify the intended active Kiosk profile/policy and the configuration actually applied after fallbacks. Show the dashboard kiosk summary only while a kiosk profile is active.

### 6. Kiosk inactivity is not persisted across appearances and resets to the wrong configuration

The approved plan requires a coarsely persisted last-interaction time and evaluation on the next interaction/appearance. The implementation stores only an in-memory `Date`:

- `Keyboard/KeyboardViewController.swift:44-46`
- `Keyboard/KeyboardViewController.swift:969-1009`

`viewWillAppear` resets the clock before checking elapsed time. Leaving the host app for longer than the timeout and returning can therefore preserve the previous operator’s clipboard/tape state.

The timeout also hard-codes the reset destination to Default/Numpad:

- `Keyboard/KeyboardViewController.swift:998-1005`

The approved behavior is to return to the active profile’s configured default pack/page. `KioskSessionPolicy.activePolicy` decodes only policy fields, so the extension cannot perform the required reset.

**Required fix:** persist coarse interaction time in the app group, evaluate before refreshing it on appearance/interaction, and decode the active profile’s reset pack/page. Add cross-appearance and custom-kiosk-profile tests.

### 7. Kiosk inactivity can fire during active use

The clock is updated on appearance and document text changes only:

- `Keyboard/KeyboardViewController.swift:228`
- `Keyboard/KeyboardViewController.swift:376-384`

Overlay interaction, calculator/tax work, pack/page changes, cursor movement, and other non-text activity do not count. An operator can be actively using an overlay when the timer dismisses it and clears data.

The repeating timer is not invalidated in `viewWillDisappear` or `deinit`.

**Required fix:** route every meaningful keyboard/overlay interaction through one kiosk-activity function, evaluate persisted elapsed state before recording the new activity, and explicitly manage timer lifecycle.

### 8. QWERTY word deletion ignores its feature preference

The new backspace integration always passes `wordDeleteEnabled: true`:

- `Keyboard/Libraries/QwertyPageHost.swift:677-699`

This enables destructive whole-word deletion even when `FeatureFlags.backspaceWordDelete` is off. The long-press recognizer also waits 0.5 seconds before starting a policy that adds another 0.35-second delay, producing roughly 0.85 seconds before the first repeat rather than the specified 0.35 seconds.

**Required fix:** pass the real feature preference and make one timing source own the initial delay. Test the UIKit integration, not only the pure policy.

### 9. Space-bar cursor mode still has no required hold

A plain pan recognizer is attached to Space and activates cursor mode as soon as panning begins:

- `Keyboard/Libraries/QwertyPageHost.swift:633-655`
- `Keyboard/Libraries/QwertyPageHost.swift:833-836`

The approved behavior requires a hold first, an active visual state, and preservation of a normal Space tap.

**Required fix:** implement hold-then-pan state, update/restore the Space label or visual state, and verify tap, quick swipe, long-press drag, cancellation, VoiceOver, and Reduce Motion.

### 10. Required iPad keyboard layouts remain dead settings

`QwertyLayoutMode` and `NumpadPlacement` are stored and profiled, but their geometry helpers have no production callers. QWERTY rows still fill the view bounds, and the numpad path never consumes `UserPrefs.numpadPlacement`.

This means centered, split, compact-left/right, full-width, and centered kiosk placement are not implemented despite being core iPad scope.

**Required fix:** apply the resolvers to live keyboard layout, including custom side columns and floating/narrow contexts. Add UI/snapshot coverage for every mode and placement.

### 11. Profile import/export and managed configuration remain nonfunctional

`ManagedProfileConfiguration` has no production caller. There is no:

- `ProfileImportCoordinator`;
- document-picker import;
- activity-controller export;
- collision UUID handling;
- managed digest/idempotent application;
- `lock_profile_editing` enforcement;
- visible invalid-management diagnostic.

These are approved Task 16 deliverables, not optional polish.

**Required fix:** complete the end-to-end import/export and managed launch path, including hostile input, collision, unchanged-digest, invalid-management, and editing-lock tests.

### 12. Touch personalization is still not scoped by device/layout context

`QwertyPersonalizationContext` exists but has no production caller. `QwertyPageHost` continues loading and storing one unscoped `QwertyTouchPersonalization` blob.

Phone offsets can therefore affect iPad, and future centered/split/compact layouts will reuse incompatible touch models.

**Required fix:** implement the approved versioned context-keyed persistence envelope and one-time legacy phone/automatic migration before enabling the new iPad layouts.

## P2 — Important correctness and quality findings

### 13. Correction feedback/undo state is absent

The bar now renders three slots, but it still rebuilds buttons rather than maintaining a typed `State`, and it has no corrected state, visual correction marker, or typed-literal undo chip. Only immediate Backspace can revert.

This leaves Task 9 incomplete.

### 14. Long-press alternates do not meet the interaction or accessibility contract

The implementation uses an action sheet instead of a finger-tracked callout. It stores the base character in `accessibilityHint`, replacing a meaningful VoiceOver hint with an unexplained letter:

- `Keyboard/Libraries/QwertyPageHost.swift:837-875`

It also inserts lowercase alternates when Shift/Caps requires uppercase. There are no production interaction tests.

### 15. Explicitly added dictionary words are not protected

`addExplicit` records one acceptance, while autocorrect protection requires three:

- `NumPad/Libraries/Qwerty/QwertyPersonalDictionary.swift:23-24`
- `NumPad/Libraries/Qwerty/QwertyPersonalDictionary.swift:58-73`

A user can deliberately add a word and still have it autocorrected. The UI has no add/remove behavior tests.

### 16. Typing counters are neither complete nor cross-process atomic

`NSLock` protects only one process. It cannot coordinate the container app and Keyboard extension while both modify the app-group dictionary:

- `NumPad/Libraries/TypingQualityCounters.swift:19-73`

Normal Backspace, correction reverts, page switches, and abandoned sessions are not recorded. Suggestion-shown can be incremented repeatedly for the same visible suggestions. The new key also bypasses `Constants`.

### 17. The confidence “test” is not a valid release gate

`QwertyConfidenceGateSweepTests`:

- measures only the tiny final decision function after spell checking and ranking;
- does not use the complete production candidate pipeline;
- intentionally passes when precision/top-three gates fail;
- writes a timing-dependent Markdown file into the repository.

The clean review run changed that tracked file solely because p95 moved by 0.001 ms. The retained 0.048 ms is not end-to-end correction latency.

Default-off is correct, but the app still exposes a normal Autocorrect switch for a measured 82.67%-precision policy without warning.

### 18. Profile document export can create data its importer rejects

`KeyboardProfileDocument.encode` performs base profile validation only. Structural custom-layout validation happens during decode. Export should validate with the same complete rules as import.

### 19. iPad dashboard presentation is improved but does not meet the layout contract

The detail table is pinned to the complete secondary width:

- `NumPad/Controllers/DashboardViewController.swift:38-43`

There is no maximum readable-width container, the readiness/fallback strings expose raw enum descriptions, and Kiosk Readiness appears for non-kiosk profiles. There is still no `IPadSettingsTests` suite.

### 20. Profile editor and release-quality work remain incomplete

The editor still cannot edit custom layout, handedness, behavior/clipboard settings, QWERTY layout mode, numpad placement, or kiosk policy. New strings have not received a complete localization sweep. VoiceOver, Dynamic Type, Reduce Motion, contrast, warning audit, screenshots, and the physical-device/typing matrix remain blocked.

## Test-quality corrections

- The UI test named `BuiltInsVisibleActivateAndDuplicate` verifies the Activate button exists but never activates a profile.
- UI launch support does not reset app-group state, so prior simulator state can influence results.
- Deep-link tests use a simplified hierarchy with the split controller as a direct child. The real SceneDelegate passes the outer storyboard navigation controller, and the router does not recursively find the embedded split secondary.
- Add direct tests for CloudSyncProfiles; none exist.
- Do not write source/release artifacts from XCTest.

## Model/provenance finding

The handoff states:

> All Round-2 remediation commits were implemented with Grok 4.5 (no Opus).

Git metadata shows only `Cursor <cursoragent@cursor.com>` co-authorship and cannot prove the underlying inference model. The owner directly observed an attempted Opus 4.8 delegation, so the blanket “no Opus” assertion is not verified and should be removed.

The next handoff must:

1. acknowledge that an Opus delegation was attempted;
2. identify whether any committed files or reasoning were produced or influenced by it;
3. re-review or reimplement any affected work using the owner-approved model;
4. never change or delegate to another model without discussing it with the owner first.

No Opus, Claude, or alternate model was used for this Codex review. The independent review used the currently assigned Codex model without an override.

## Next review gate

Do not return this branch as release-ready until:

1. Every P1 finding above is resolved with integration tests.
2. Every approved task is end-to-end wired or explicitly removed from scope by the owner.
3. The confidence harness measures the production pipeline and has no source-tree side effects.
4. The iPad settings/dashboard and every keyboard layout mode pass dedicated UI coverage.
5. Kiosk timeout passes cross-appearance, active-overlay, configured-reset, clipboard, and tape tests.
6. Import/export and managed configuration pass hostile-input and idempotence tests.
7. Clean unit and full UI suites pass from clean DerivedData.
8. Accessibility, localization, privacy/docs, warning, screenshot, and physical-device matrices are complete.
9. No Apple archive, upload, TestFlight distribution, or App Store submission is performed before the next Codex review.

