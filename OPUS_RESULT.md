# OPUS_RESULT — branch map audit

**What changed:** added `docs/BRANCH_MAP.md` (only file committed). This result file is left uncommitted.
**Commit:** `aba66476` on `key/opus-branch-map` (parent `478430f5`). Not pushed.

**Method / commands (read-only):** `git worktree list`, `git branch -a`, `git merge-base`, `git rev-list --left-right --count 478430f5...<ref>`, `git merge-base --is-ancestor` matrix, `git log`, `git show --stat`, `git grep <ref>`, `git cherry 478430f5 <ref>`, `git --no-optional-locks -C <wt> status --porcelain | wc -l`. No checkout/stash/reset/delete anywhere else. No builds, no simulators, no tests (doc-only task, so there was nothing to test).

**Key findings:**
- LIVE line = `master` (2.0, stale) plus 7 commits. Everything else is one roughly 200-commit unshipped chain off `a1cdef7c`.
- `919876c3` (in `codex/keyboard-studio-ux`) makes the Studio tab bar the iPhone root. 16 refs carry it. Only `rel-2.1.1-home-shell-settings` / `key/opus-home-shell-harden` reverse it.
- QWERTY is in every descendant of `feat/full-keyboard-v1`. LIVE has none.
- Subscription SKUs appear only in `fec4ea6b` (stripped by `11296b01`). No branch tip carries them, but dormant `isProSubscriptionActive` plumbing remains in LIVE.
- Fixes that never reached LIVE: rating prompt never fires (`6e62fb78`), "FREE" copy in en-AU/GB/CA descriptions (`28640521`), first-run upsell default (`154ded03`), and all of `feat/onboarding-2` (0/31 commits in LIVE).

**Open risks:**
- The main checkout `~/NumPad` has 48 uncommitted entries on `grok/usability-qwerty-ipad-kiosk`. Not inspected.
- The home-shell branch is stamped 2.1.1 (16), isn't based on LIVE, and enables QWERTY for Pro users by default (RC `full_keyboard_enabled: true`).
- Remote-tracking refs weren't fetched, so they may be stale. Whether 2.0.1/2.0.2 shipped from the off-master branches can't be told from git alone.
