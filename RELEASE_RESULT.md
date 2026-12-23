# NumPad 2.1.1 RELEASE Result — App Review (bugfix)

**When:** 2026-09-27 22:18:08 PDT  
**Authorized by:** James (via CoS) — SUBMIT bugfix cut  
**Worktree:** `/Users/jamespikover/NumPad/.worktrees/rel-2.1.1-bugfix`  
**Branch:** `james/rel-2.1.1-bugfix`  
**Base SHA (live 2.1.0 cut):** `11296b01451991a95f782cefc472292e21ce7759` (`11296b01`)  
**Archived tree SHA:** `478430f5b9cc3c886bc2e95e10d8f573b2a30c1c` (`478430f5`) — `chore(2.1.1): stamp 2.1.1 (15) for App Store bugfix push`  
**Method:** archive/export/altool + ASC API JWT (key `5TKV4B55P8`)

## Outcome: **SUBMITTED — WAITING_FOR_REVIEW**

| Field | Value |
|-------|-------|
| App id | `1072547160` (`com.morevoltage.NumPad`) |
| Version string | **2.1.1** |
| Version id | `b65b569a-3ad8-4356-876e-8ac4db77caae` (existing PREPARE_FOR_SUBMISSION; reused) |
| Version state | `WAITING_FOR_REVIEW` |
| releaseType | `AFTER_APPROVAL` |
| usesIdfa | `False` |
| Build number | **15** |
| Build id attached | `56325267-a4f0-4fa9-bede-1908b67bd31d` |
| Delivery UUID | `56325267-a4f0-4fa9-bede-1908b67bd31d` |
| Build processingState | `VALID` (uploaded 2026-09-27 22:15:06 PT) |
| usesNonExemptEncryption | `False` |
| Review submission id | `c7d18159-f869-4609-b24e-15f31ddaa522` |
| Review submission state | **WAITING_FOR_REVIEW** |
| Submitted at | 2026-09-27 22:17:55 PDT (ASC `2026-09-28T05:17:55.426Z`) |
| Review item id | `YzdkMTgxNTktZjg2OS00NjA5LWIyNGUtMTVmMzFkZGFhNTIyfDZ8ODkxNTUzODk1` |

## What’s New
Set on **en-US** plus en-GB/CA/AU and all other empty locales (50 total) with:

```
Bug Fixes

• Maintenance update
```

## Binary path
- Worktree created from `11296b01` only (no home-shell `988aaf54`, no dirty main, no Studio/QWERTY WIP)
- Stamp commit only delta vs live 2.1.0: MARKETING 2.1.1 / CURRENT_PROJECT_VERSION 15 + release_notes
- Archive: `/tmp/numpad-211-bf/NumPad.xcarchive` → IPA `/tmp/numpad-211-bf/NumPad.ipa` (~4.3 MB)
- IPA Info.plist verified: **2.1.1 / 15** (app + Keyboard.appex)
- altool: UPLOAD SUCCEEDED

## Hard rules honored
- Attached **only** fresh build `56325267…` (refused expired 2017 build 15 `69ae253e…`; did **not** attach build 14 `4837f0c2…`)
- No monthly/annual ASC SKUs
- No Search Ads / Treatment A / CPP edits
- No edits to dirty `~/NumPad` main checkout
- No git push to GitHub
- releaseType = AFTER_APPROVAL

## Errors
None. Submit completed successfully.
