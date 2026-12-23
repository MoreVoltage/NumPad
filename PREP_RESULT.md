# NumPad 2.1.0 PREP Result (submit gate — NOT submitted for review)

**When:** 2026-09-05 ~21:56 PT  
**Worktree:** `/Users/jamespikover/NumPad/.worktrees/rel-2.1.0-paywall-sub`  
**Branch:** `james/rel-2.1.0-paywall-sub`  
**HEAD SHA:** `00f37ce521516fc50d6acac72ef5ffbfa4debf5b`  
**Version / build:** MARKETING `2.1.0` / CURRENT_PROJECT_VERSION `13`  
**PR:** https://github.com/MoreVoltage/NumPad/pull/10 — **left DRAFT** (blocker)

## 1. Unit tests (`NumPadTests` @ QA-iPhone17)
- **Result:** FAIL
- **Counts:** 308 executed, **1 failure**, 0 unexpected
- **Failure:** `PackCatalogTests.test_catalog_totalsEightProducts` — `XCTAssertEqual failed: ("10") is not equal to ("8")` (catalog grew with subscription SKUs; test still expects 6 packs + pro + earlybird = 8)
- Log: `/tmp/numpad-210-gm/unit-tests.log`

## 2. Archive / export
- **Archive:** OK → `/tmp/numpad-210-gm/NumPad.xcarchive`
- **Export:** OK → `/tmp/numpad-210-gm/NumPad.ipa` (~4.5 MB)
- IPA Info.plist verified: **2.1.0 / 13**

## 3. TestFlight upload (NOT submit for review)
- **Result:** UPLOAD SUCCEEDED
- **Tool:** `xcrun altool --upload-app`
- **Delivery UUID:** `d02f99e2-3369-4630-9cf0-667009e90320`
- Processing/valid ASC build id: not polled (upload ack only); expect processing in ASC shortly for build 13 / 2.1.0

## 4. Sit — paywall language flip (submit SHA, QA-iPhone17)
- **Result:** PASS
- Ran `NumPadUITests/ScreenshotCaptureTests/testSlot01_store` (+ temporary assert that legacy string is absent; patch reverted)
- Present: `Pro unlocks every pack and theme. Subscribe, or buy once.`
- Absent: `One-time purchase. No subscription, ever.`
- Screenshot: `/tmp/numpad-210-sit-screens/01-store.png` (also UUID-named PNG + manifest.json)
- Note: legacy key still exists in `*.lproj/Localizable.strings` but is not shown on store hero

## 5. PR undraft
- **Undraft:** NO — unit test blocker above
- PR remains draft OPEN at HEAD `00f37ce5…`

## Hard rules honored
- No submit_for_review / deliver submit / ASC Add for Review
- No ASC subscription SKU creation
- No edits to dirty `~/NumPad` main — worktree only
- No QWERTY branches / Search Ads

## Blockers
1. **Unit test:** update `PackCatalogTests.test_catalog_totalsEightProducts` (and any related comments) for the new 10-product catalog before undraft / green CI.

---

## PackCatalogTests fix + merge-gate (2026-09-05 ~21:59 PT)

**HEAD SHA:** `36fea9501a020ed8c353374be8e2ab27b41cea8c`  
**Commit:** `test(2.1.0): PackCatalog totals include subscription product IDs`  
**Delta vs TF IPA:** test-only since `00f37ce5` — binary/paywall unchanged; **no re-archive**

### Unit retest (`NumPadTests` @ QA-iPhone17)
- **Result:** PASS
- **Counts:** 308 executed, **0 failures** (0 unexpected)
- Destination: `platform=iOS Simulator,id=37B2DC99-7B78-441D-9F09-220DA1D51CDD`
- DerivedData: `/tmp/numpad-210-dd2`
- Log: `/tmp/numpad-210-test-rerun.log`
- xcresult: `/tmp/numpad-210-dd2/Logs/Test/Test-NumPad-2026.09.05_21-58-10--0700.xcresult`

### PR undraft
- **Undraft:** YES — `gh pr ready 10`
- PR https://github.com/MoreVoltage/NumPad/pull/10 is **OPEN, not draft** at HEAD `36fea950…`
- **Not** submitted for review; **no** ASC SKUs created

### TestFlight note
- TF IPA remains from archive SHA `00f37ce5` (build 2.1.0 / 13). Test-only delta since; paywall binary unchanged — no re-archive/re-upload.


---

## Live-monetization-only cut (2026-09-05 ~23:16 PT)

**HEAD SHA:** `11296b01451991a95f782cefc472292e21ce7759` (`11296b01`)  
**Commit:** `fix(2.1.0): ship live monetization only — strip sub CTAs/IDs`  
**Version / build:** MARKETING `2.1.0` / CURRENT_PROJECT_VERSION **`14`**  
**James LOCK:** no monthly/annual ASC; lifetime only (strip already committed).

### Shipping-path checks
- `pro.sub.monthly`: **absent** (no Swift hits)
- `makeCTAStack`: **absent** (no Swift hits)
- Reassurance: `Pro unlocks every pack and theme.` in `StoreViewController+Hero.swift` (no Subscribe suffix)
- `"Subscribe"` / `No subscription, ever.` shipping UI strings: **absent**

### 1. Unit tests (`NumPadTests` @ QA-iPhone17)
- **Result:** PASS
- **Counts:** 308 executed, **0 failures** (0 unexpected)
- Destination: `platform=iOS Simulator,id=37B2DC99-7B78-441D-9F09-220DA1D51CDD`
- DerivedData: `/tmp/numpad-210-live-dd`
- Log: `/tmp/numpad-210-live-unit-tests.log`
- xcresult: `/tmp/numpad-210-live-dd/Logs/Test/Test-NumPad-2026.09.05_23-11-34--0700.xcresult`

### 2. Archive / export
- **Archive:** OK → `/tmp/numpad-210-live/NumPad.xcarchive`
- **Export:** OK (ExportOptions reused from `/tmp/numpad-210-gm/ExportOptions.plist` — app-store-connect, automatic, team `NNRNHY2N8B`)
- **IPA:** `/tmp/numpad-210-live/NumPad.ipa` (~4.3 MB)
- IPA Info.plist verified: **2.1.0 / 14**

### 3. TestFlight upload (NOT submit for review)
- **Result:** UPLOAD SUCCEEDED
- **Tool:** `xcrun altool --upload-app` (API key `5TKV4B55P8`, issuer from `~/.appstoreconnect/api_key_info.json`)
- **Delivery UUID:** `4837f0c2-a87e-48f6-86ce-b72a51c3696a`
- Processing/valid ASC build id: not polled (upload ack only); expect processing in ASC for build **14** / 2.1.0

### 4. Sit — live-only paywall (QA-iPhone17)
- **Result:** PASS
- Ran `NumPadUITests/ScreenshotCaptureTests/testSlot01_store` with temporary absence asserts (reverted; tree clean aside from this PREP_RESULT.md)
- Present: `Pro unlocks every pack and theme.`
- Absent: `Subscribe` (staticTexts + buttons CONTAINS) and `No subscription, ever.`
- Screenshot: `/tmp/numpad-210-live-sit/01-store.png` (+ UUID PNG + manifest.json)
- DerivedData: `/tmp/numpad-210-live-sit-dd`
- Log: `/tmp/numpad-210-live-sit/sit-store.log`

### Hard rules honored
- **No git push** (Auto-review previously blocked push; local may be ahead of origin — left unpushed)
- No submit_for_review
- No ASC monthly/annual subscription SKU creation
- No edits to main checkout — worktree only

### Blockers
- None for TF upload / live-only binary. Push of `11296b01` still blocked/deferred (do not push from this prep).
