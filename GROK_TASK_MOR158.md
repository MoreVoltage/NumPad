# MOR-158 — Paywall: lock-tap Pro, first-run off, Early Bird not the hero

You are Grok Build on James's Mac. Implement this ticket in THIS worktree only.
Repo worktree: /Users/jamespikover/NumPad/.worktrees/mor-158-paywall
Branch: james/mor-158-paywall-lock-tap-pro-first-run-off-early-bird-not-the-hero
Base: origin/master (shipping 2.0.2). Do NOT touch /Users/jamespikover/NumPad main (dirty grok/usability-qwerty-ipad-kiosk).
Do NOT enable Glide. Do NOT claim smarter-than-Apple. Do NOT mix Jewish content. Do NOT submit to App Store/TestFlight.

Linear: https://linear.app/morevoltage/issue/MOR-158
Draft PR only.

## Goal
James wants more IAP, especially Pro, but NOT a first-run Pro push. The buy moment is the first locked pack or locked key tap (numpad://store-preview?source=pack_picker / key_lock). New users must see $11.99 Pro as the hero CTA, never Early Bird $5.99. Keep the Early Bird SKU (numpad.pro.lifetime.earlybird) for restore plus win-back of old/free buyers.

## Current code (origin/master)
- RemoteConfigManager.configureDefaults() sets first_run_upsell_enabled to true (NumPad/Libraries/SharedExtensions.swift around line 1433).
- Keyboard-target stub RemoteConfigManager.firstRunUpsellEnabled is also true (around line 1549).
- ViewController.presentFirstRunUpsellIfNeeded() presents Early-bird first-run (presentEarlyBirdFirstRunUpsell) WITHOUT checking the RC flag whenever EarlyBird.isCurrentlyActive, and New-buyer first-run (presentNewBuyerFirstRunUpsell) gated by RC.
- Store hero CTA already buys StoreManager.shared.proProduct with fallback $11.99 (StoreViewController+Hero.swift makeCTAButton).
- Store Pro section shows a second Early Bird row while EarlyBird.isCurrentlyActive (StoreViewController.swift). Keep that as win-back for eligible users who opened the store themselves. It is NOT the hero.
- Product IDs: ProductCatalog.pro / ProductCatalog.proEarlyBird. Restore already treats both as Pro.

## Required behavior
1. First-run upsell OFF by default: RC default first_run_upsell_enabled = false. Stub default false too.
2. Gate BOTH first-run presenters (early_bird AND new_buyer) on RemoteConfigManager.shared.firstRunUpsellEnabled. When the flag is false (the default), neither launch/foreground presenter opens the Store. Session-milestone upsell can stay as-is (not this ticket).
3. Lock-tap / pack picker still opens the contextual paywall. Do not break DeepLinkRouter store-preview?source=pack_picker or key_lock. Hero copy for those sources stays context-aware.
4. New users: hero CTA is always lifetime Pro ($11.99), never Early Bird. Do not make makeCTAButton purchase earlyBirdProduct.
5. Early Bird SKU stays in ProductCatalog.allProductIDs. Restore of Early Bird still grants Pro. Eligible pre-2.0 users who open Store can still see the secondary Early Bird row and buy it. Do not delete the SKU or StoreKit product.
6. Do not restage Treatment A PPO. Do not edit App Store metadata.

## Tests first (TDD)
Add/extend unit tests in NumPadTests before production edits:
- RC/stub default for first_run_upsell_enabled is false (if there is no injectable RC, extract a tiny pure default constant and test that; do not add a Firebase test harness).
- A helper that decides "should present first-run upsell" returns false when the flag is false, even if Early Bird is active or new-buyer trigger is available. Returns true only when flag is true AND the existing funnel conditions hold.
- New-user / non-eligible: hero buy product id is lifetime Pro, not earlybird.
- ProductCatalog.allProductIDs still contains proEarlyBird.
- Existing EarlyBirdTests and DeepLinkRouterTests still pass.

Watch the new tests fail, then implement the minimum code to pass.

## Verify
Run unit tests (NumPadTests) with xcodebuild against a simulator destination. Prefer iPhone 17 / iOS 26.5. Use a unique -derivedDataPath under /tmp/numpad-mor-158-dd so you do not collide with the preview job. Do not hijack QA-Matrix-Bumble.

## Ship
- Commit on this branch with a conventional message (fix/feat, MOR-158 in body).
- Push to origin.
- Open a draft PR with gh pr create --draft. Title like: fix(store): default first-run Pro upsell off; keep lock-tap paywall
- Body: link MOR-158, list acceptance, note no App Store submit.
- Write /Users/jamespikover/NumPad/.worktrees/mor-158-paywall/GROK_RESULT.md with: PR URL, test command plus result, files changed, any blocker.

Do not merge. Do not submit. Do not message anyone.
