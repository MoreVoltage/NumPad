# GROK_RESULT — NumPad 2.0.3 What's New

Draft PR (not merged, not submitted to ASC):
https://github.com/MoreVoltage/NumPad/pull/9

Branch: `james/rel-2.0.3-whats-new-notif` @ 949716e8
Base: `origin/master` @ a1cdef7c
Worktree: `/Users/jamespikover/NumPad/.worktrees/rel-2.0.3`

## Version
- MARKETING_VERSION **2.0.3**
- CURRENT_PROJECT_VERSION **12**
- Targets: NumPad Debug/Release, Keyboard Debug/Release

## What's New one-liner
Open NumPad once after this update to see what's new and turn on a single reminder for future updates.

## Paths

Shared gate (app + keyboard):
- `NumPad/Libraries/WhatsNew.swift`
- `NumPad/Libraries/SharedExtensions.swift` (`whatsNewLastSeenVersion`, `whatsNewNotificationScheduled`)

App (release deep link, sheet, one local notification):
- `NumPad/Libraries/AppDeepLink.swift` (`numpad://whats-new` parsed without DEBUG)
- `NumPad/Libraries/WhatsNewNotification.swift` (id `numpad.whatsnew.once`, 24h, not EarlyBird)
- `NumPad/Controllers/WhatsNewViewController.swift`
- `NumPad/Controllers/Base/ViewController.swift`
- `NumPad/AppDelegate.swift`

Keyboard chip (not MathPreviewChipView):
- `Keyboard/Views/WhatsNewChipView.swift`
- `Keyboard/KeyboardViewController.swift`

Store listing:
- `fastlane/metadata/en-US/release_notes.txt`
- same English copy in all 50 locales (including `he/`; no Hebrew rewrite)

Tests:
- `NumPadTests/WhatsNewTests.swift`

## Tests
`xcodebuild test -workspace NumPad.xcworkspace -scheme NumPad -destination 'platform=iOS Simulator,id=37B2DC99-7B78-441D-9F09-220DA1D51CDD' -derivedDataPath /tmp/numpad-203-dd -only-testing:NumPadTests`

QA-iPhone17. Never Shots-6.9.

- **308 passed**, 0 failed
- New: 17 (WhatsNewGateTests 7, AppDeepLinkTests 5, WhatsNewNotificationTests 5)

## Left off this cut
- Paywall PR #6 not merged/cherry-picked
- Not called 2.1 (QWERTY)
- No App Store Connect upload / Add for Review
- No App Preview upload
- `GROK_TASK_203.md` and `run-grok.sh` not committed
