# What’s New + 24h Review Campaign (2026-07-26)

Campaign ID: `2026-07-features` (`WhatsNewCampaign` / `WhatsNewPromo`).

## User paths

1. **In-keyboard promo chip** — slim banner above the numpad when the campaign is incomplete and not dismissed. Tap opens `numpad://features-guide?source=keyboard_promo` (Features & Guide). Close (X) dismisses for this campaign only.
2. **App open** — Features & Guide wizard once; soft-ask for notifications; schedule local +24h review notification; register for remote push (APNs → FCM) when authorized.
3. **Review** — local notification at +24h and/or in-app alert on next open after 24h → `SwiftRater.rateApp`.

## Push (APNs + Firebase Messaging)

- `aps-environment` entitlement on the NumPad app target.
- `FirebaseMessaging` pod; `PushRegistration` registers after notification auth (What’s New / Early Bird soft-asks, and cold launch when already authorized).
- Device tokens land in Firebase; send campaigns from the Firebase Console (or a future server). Still requires the user to open the app once to accept notifications — keyboard-only users are reached via the promo chip first.

## Limits

Users who never open the container app and never tap the keyboard promo cannot receive remote or local “What’s New” alerts. The chip is the owned channel for keyboard-only users.
