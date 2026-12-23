# Prompt for Grok 4.5 — Complete the Usability/QWERTY/iPad/Kiosk Branch

You are continuing implementation on:

- Repository: `/Users/jamespikover/NumPad`
- Workspace: `NumPad.xcworkspace`
- Branch: `grok/usability-qwerty-ipad-kiosk`
- Reviewed commit: `bb24b82c`
- Baseline: `d9606559`

Read these files in full before changing code:

1. `AGENTS.md`
2. `docs/superpowers/specs/2026-07-23-usability-qwerty-ipad-kiosk-design.md`
3. `docs/superpowers/plans/2026-07-23-usability-qwerty-ipad-kiosk.md`
4. `docs/release/2026-07-23-codex-review.md`
5. `docs/release/2026-07-23-usability-qwerty-ipad-kiosk-handoff.md`

The previous handoff is not release-ready. Treat every finding in the Codex review as required. Do not submit, upload, archive for distribution, or send anything to Apple. Return the completed branch to Codex for another review.

## Working rules

- Preserve `Auto-Company/` exactly as-is. It is untracked user work: do not read, modify, stage, or delete it.
- Preserve all unrelated user changes.
- Use UIKit and the existing architecture; do not introduce SwiftUI.
- Keep the Keyboard extension within its memory constraints.
- Use `UserDefaults.group`, `Constants`, and `SettingsSync` for shared settings.
- Use `Monetization` as the single entitlement source of truth.
- Do not weaken, skip, or rewrite tests merely to produce green output.
- Do not claim a pure helper type completes a feature. The production UI/runtime path and end-to-end tests must use it.
- Implement in small, reviewable commits. Record the exact commands and xcresult paths.
- If a physical-device gate cannot be run, report it as blocked; never infer a pass.

## Required implementation order

### Phase 1 — Restore application correctness

1. Fix the iPad root architecture so iPhone and iPad share launch/foreground orchestration:
   - onboarding and first-run flows;
   - StoreKit startup and foreground refresh;
   - CloudSync start/pull/push;
   - Remote Config first-run application;
   - counter flushing;
   - pending URL and debug-route handling.
2. Add an explicit deep-link router that presents from the active iPhone or iPad navigation context.
3. Add tests for iPad cold launch, foreground refresh, and `numpad://store-preview`.

Do not proceed while the iPad root bypasses existing lifecycle behavior.

### Phase 2 — Make profiles safe and deterministic

1. Replace `.testFixture` production defaults with explicit real defaults.
2. Add exact expected-value tests for Standard, Calculator, Finance, Inventory, Writing, Accessibility, and Kiosk.
3. Replace the incomplete profile entitlement model with the real pack/theme/custom/QWERTY/kiosk entitlement source of truth. Test every à-la-carte pack.
4. Define an atomic profile-apply contract:
   - validate first;
   - prevalidate and persist the complete desired profile snapshot;
   - resolve and expose fallbacks;
   - clear omitted custom configuration;
   - apply all settings;
   - persist active identity and snapshot consistently;
   - notify once;
   - surface failures or roll back without leaving a partially applied keyboard.
5. Reapply edits immediately when the edited profile is active.
6. Replace swallowed `try?` persistence failures with user-visible, testable error paths.
7. Stamp migration complete only after a successful save; preserve retry/diagnostics on failure.
8. Structurally validate imported custom-keyboard rows, counts, tokens, actions, and supported schema before saving.
9. On CloudSync pull, validate and transactionally apply the selected remote profile rather than updating only its identity/blob.
10. Complete import/export and managed-configuration integration with safe errors.
11. Complete the profile editor for every field in the schema, including entitlement-aware choices.
12. Add confirmed deletion and leave both model and UI unchanged on persistence failure.
13. Fix iPad action presentation with a popover anchor or context menus and stable accessibility identifiers.

### Phase 3 — Deliver a real iPad and kiosk experience

1. Build the approved iPad dashboard:
   - accurate keyboard/full-access status;
   - active profile and fallback state;
   - live preview;
   - a real Try It text field;
   - readiness summary;
   - direct, functioning profile/kiosk actions.
2. Replace the stretched phone-list layout with intentional, readable-width split-view composition for 11/13-inch portrait/landscape, Split View, and Stage Manager.
3. Ensure Feedback and Rate remain real actions and the three appearance/layout rows remain real switches. Never route them to a dummy dashboard.
4. Make kiosk readiness factual:
   - active profile successfully applied;
   - entitlement fallback accurately reported;
   - Try It confirmed by actual text entry;
   - Full Access described honestly;
   - Guided Access limitations described honestly.
5. Enforce administrator authentication at every profile-edit entry point when the active kiosk policy requires it.
6. Wire inactivity timeout/reset, overlay dismissal, result-tape clearing, and clipboard-history clearing into the Keyboard extension and test them end-to-end.
7. Ensure the shared kiosk policy types are members of the Keyboard target and avoid retaining prior-session clipboard data.

### Phase 4 — Finish QWERTY behavior end-to-end

1. Unify numpad/QWERTY height resolution using trustworthy host window/screen dimensions. Cover page switches, settings sync, rotation, floating keyboard, multitasking, and every preset.
2. Complete the stable three-slot suggestion bar state and production rendering.
3. Wire alternates and punctuation insertion through the host.
4. Replace prior backspace/cursor behavior with the approved policies and integration tests.
5. Complete personalization context migration and the personal-dictionary UI without storing private text in analytics.
6. Apply layout geometry to the actual keyboard view for all supported modes and placements.
7. Compute real autocorrect checker/frequency/runner-up features. Run the required corpus sweep and retain results.
8. Keep autocorrect default-off and unavailable for release unless every approved accuracy, coverage, top-three, and latency threshold passes. Do not lower thresholds.
9. Instrument privacy-safe counters on real events and flush them without losing data on failed delivery.
10. Make app/extension counter updates and drains safe against concurrent read-modify-write races.

### Phase 5 — Release-quality verification

1. Complete localization for all new strings and built-in profile names.
2. Complete VoiceOver, Dynamic Type, Reduce Motion, contrast, and touch-target checks.
3. Update privacy and kiosk documentation to match actual behavior.
4. Run all unit and UI tests from clean DerivedData.
5. Run the simulator/device matrix listed in the plan, including at least:
   - small/large iPhone;
   - 11-inch and 13-inch iPad;
   - portrait/landscape and multitasking;
   - Full Access on/off;
   - iPad floating keyboard;
   - kiosk inactivity;
   - five-minute numpad and QWERTY typing sessions.
6. Fix the ambiguous iPad `Profiles` UI query and ensure the test reaches Activate/Edit/Duplicate/Delete without a popover crash.
7. Remove conditional assertions that let UI tests pass without exercising the intended action.
8. Re-run a clean warning audit.

## Required final handoff

Provide:

- an ordered commit list;
- exact baseline and final implementation SHAs;
- task-by-task mapping with no “done” status for unwired helpers;
- commands, counts, destinations, and absolute xcresult paths;
- retained autocorrect corpus metrics;
- screenshots for iPhone and both target iPads;
- migration/corrupt-data/hostile-import evidence;
- accessibility/localization/privacy evidence;
- the physical-device matrix with explicit pass/fail/blocked results;
- a short list of any genuinely remaining risks.

End the handoff with this exact statement:

> No Apple archive, upload, TestFlight distribution, or App Store submission was performed. The branch is ready for Codex review.
