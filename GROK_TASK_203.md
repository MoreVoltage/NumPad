# NumPad 2.0.3 — What's New sheet + keyboard chip + one local notification

You are Grok Build on James's Mac. Work ONLY in this worktree:
/Users/jamespikover/NumPad/.worktrees/rel-2.0.3
Branch: james/rel-2.0.3-whats-new-notif
Base: origin/master @ a1cdef7c (MARKETING_VERSION 2.0, CURRENT_PROJECT_VERSION 11).

DO NOT edit /Users/jamespikover/NumPad main (dirty grok/usability-qwerty-ipad-kiosk).
DO NOT merge or cherry-pick paywall PR #6. Leave it off this cut.
DO NOT call this 2.1 (that is QWERTY). This is 2.0.3.
DO NOT upload to App Store Connect. Do not Add for Review. Draft PR only.
DO NOT touch simulator Shots-6.9 (UDID E4A85493-77E0-4454-93D9-AECFB2CE3C01).
Utility voice. No Hebrew. No Jewish content. No "smarter than Apple." No "faster than the system keyboard." No glide.

## Why
Live listing is 2.0.2. Keyboard users rarely open the container. Update-only OS alerts do not exist. This cut is the hook: App Store What's New makes them tap Open; a one-time in-app sheet + a keyboard chip get notification permission; then one timed local alert. Default listing App Preview attaches to this version later (Shelf already staged sell-22s on CPP drafts). Do not upload the preview.

## Already on origin/master — do not confuse with this work
- EarlyBird: two campaign reminders (1h and 66h) for pre-2.0 half-off users. Keep it. Do not reuse those identifiers or copy.
- UpdatesPreprompt: one-shot UIAlert for EarlyBird-eligible users only, then requestAuthorization([.alert,.sound]) with no .provisional. Keep it. Do not gate 2.0.3 What's New on EarlyBird.
- MathPreviewChipView: live-math result chip. Unrelated. Do not overload it.
- first-run Pro upsell: not this. What's New is not a paywall.
- NotificationCenter observers for SettingsSync do not count.

## Build this
1. Version bump: MARKETING_VERSION 2.0.3, CURRENT_PROJECT_VERSION 12 (all targets in the pbxproj that currently say 2.0 / 11).

2. App Store What's New (fastlane/metadata/en-US/release_notes.txt). Goal: existing 2.0.2 users tap Open.
   Proposed one-liner (use this, or tighter utility equivalent — no Apple-bash, no "faster"):
   "Open NumPad once after this update to see what's new and turn on a single reminder for future updates."
   Then 2–4 short bullets. Do not invent QWERTY. Do not mention Early Bird. Other locales: copy the English notes (do not write Hebrew).

3. One-time What's New sheet on first container open after 2.0.3.
   - Not first-run Pro upsell. Not onboarding. Not UpdatesPreprompt.
   - Gate on marketing version: show once when current version is 2.0.3 (or this cut) and a stored last-seen What's New version is missing or older.
   - Persist in the app group UserDefaults (keyboard and container share it).
   - Deep link: numpad://whats-new (release, not DEBUG-only). Keyboard chip and cold launch both use it.
   - Sheet explains what's new in 2.0.3 in the same utility voice, then asks to allow notifications.
   - Primary: requestAuthorization with [.alert, .sound, .provisional] (provisional/quiet is the fallback if they don't tap Allow on the system dialog).
   - Do not present the sheet on top of onboarding/paywall; wait until those are gone, then one-shot.

4. Small chip on the keyboard (the surface they actually see).
   - New chip, not the math-preview chip. Small, top area, similar sizing language to MathPreviewChipView (height ~28).
   - Visible until the 2.0.3 What's New has been marked seen in the app group.
   - Tap: openContainerApp(numpad://whats-new) using the existing openContainerApp(_:) helper. Keyboard cannot request notification permission itself.
   - Hide after the container marks seen (next keyboard appearance). Do not nag every keystroke; once per appearance is fine.

5. After they allow (authorized or provisional): schedule ONE timed local notification. Not a campaign.
   - New identifier, e.g. numpad.whatsnew.once. Never EarlyBird notify1/notify2.
   - One UNTimeIntervalNotificationTrigger, repeats: false. ~24h is fine.
   - Utility copy, no Hebrew, no Apple-bash. Example body: "NumPad is ready when you need numbers. Open the app if you want the recap again."
   - If authorization is denied, schedule nothing.
   - Keyboard never schedules notifications (same rule as EarlyBird comments).

6. Tests that prove the change (unit tests preferred; UI tests only if cheap).
   - shouldPresent(lastSeen:current:) true when lastSeen is nil/older than 2.0.3, false after marked seen.
   - Chip visibility follows the same flag.
   - Scheduler adds exactly one request after grant, zero after deny; does not touch EarlyBird IDs.
   - Deep link numpad://whats-new is parsed in release (not DebugDeepLinkRoute-only).
   Unique -derivedDataPath /tmp/numpad-203-dd. Use QA-iPhone17 (37B2DC99-7B78-441D-9F09-220DA1D51CDD) if you run on a sim. Never Shots-6.9.

## Ship
Commit on this branch. Do not commit GROK_TASK / run-grok.sh.
Push and gh pr create --draft.
Title: feat(2.0.3): What's New sheet, keyboard chip, one local notification
Body: already-done vs net-new, the What's New one-liner, version 2.0.3 (12), no PR #6, no ASC.
Write GROK_RESULT.md with paths, test counts, PR URL.

Do not merge. Do not submit. Do not upload App Preview.
