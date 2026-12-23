# 07 Live Math 2.1.1: 30s overlays + post captions (r2)

**Status:** DRAFT. HOLD. Nothing posts without James's approval. No channels, accounts or schedule.
**Revises:** `captions-30s.md`, applying `review-astra-30s.md`. Timed to `trim-plan-30s-r2.md` (881 frames, 29.367s).
Works with the VO in `voiceover-script-r2.md` or with the no-VO music cue.
**Link (every caption ends with it):** https://apps.apple.com/app/id1072547160

## Astra edits: applied / rejected

All edits were checked against `raw/CAPTURE_NOTES.md`, the raw-event table in `trim-plan-30s.md`, and source 478430f5. None were rejected.

| # | Astra edit | Decision | Check |
|---|---|---|---|
| 1 | Show both taps: T3 becomes "I tap the message field" (8.70) + "99.71 on the keyboard bar" (9.25), both held to 11.20. Remove the ↓ arrow. | **Applied** | CAPTURE_NOTES clip A: the chip appeared only after an extra field tap. The trim-plan raw events put the tap at ~18.93 source = ~8.93 timeline and the chip at 19.20–19.40 = ~9.25. Dropping the arrow removes the one graphic that pointed at a UI element. |
| 2 | TikTok/Reels/Shorts math copy → "In Messages, I type 84.50*1.18 and tap the message field. I tap 99.71 on the keyboard bar to replace the expression." | **Applied** | Describes the recorded take only. It doesn't make the field tap a universal requirement, and it drops "a sum" (the example is multiplication). |
| 3 | End-card line "Type a number, get an answer" → "Tap the answer on the keyboard bar." | **Applied** (in `trim-plan-30s-r2.md` S13) | `MathPreview.swift:69-78`: a bare number has fewer than two operands, so no chip. ⚠ The old line is baked into `work/card-end.png`. A new card PNG is needed (not made here; this pass writes no image files). |
| 4 | "Paid pack" label from 12.77 (Finance already visible) through 18.96 | **Applied** | Trim plan: S05 starts at B 1.80 on the Finance keyboard (the picker opens "from Finance" at 2.03). Finance is a paid pack (`ProductCatalog.packProductID(.finance)` = `numpad.pack.finance`). |
| 5 | "Sped up" fully visible across 1.80–8.70, 12.77–15.37, 15.97–17.26 | **Applied** | Matches the speed-changed segments S02, S05+S06, S08. The 4-frame fades now sit *outside* those ranges, so they can't cut into them. |
| 6 | T7 → "Drag the comma to the bottom" + **Pro**, placed below the editor preview | **Applied** | CAPTURE_NOTES clip D: one drag, comma from the first right-column slot to the last (order period, Space, comma). "Move keys where you want them" generalised from one move. In the D still, the preview card ends at about y 975, so the pill goes at y ≈ 990–1090. |
| 7 | T8 → "Glass and Glass Dark" + **Pro** | **Applied** | The exact theme names (CAPTURE_NOTES E-light/E-dark). Both are premium. |
| 8 | Replace the X body (241/280) | **Applied** | Recounted with the URL as 23: **241**. "Date and fraction packs are paid" (Date & Time and Cooking & Baking have `numpad.pack.*` IDs). "Parts of pack switching are sped up" (S05, S06, S08 sped up; S07 at 1x). |
| 9 | Platform limit table | **Accepted, recounted** | See the counts at the bottom. All are well inside the limits. |

## Honesty rules (carried over; rule 1 updated)

- The result shows **on the keyboard bar**. Never say "floats above your cursor", "as you type" or "instantly".
  **In this take the chip appeared after a tap on the message field. Overlays and captions show that tap.
  They describe it as what happened here, not as a rule.**
- No converter, unit-conversion or recipe-scaling claims. Clip C and the Convert footage are cut.
- Siri isn't shown, so don't mention it.
- Typing and pack navigation are sped up (S02, S05, S06, S08), so they get an on-screen "Sped up" label.
  Captions that imply real time also disclose it.
- No speed or performance numbers.
- Every pack shown (Finance, Date & Time, Cooking & Baking) is a paid pack. The custom layout and Glass are **Pro**. All of it was
  captured with a DEBUG Pro entitlement.
- Avoid "in any app" (third-party keyboards don't run in every field). Say "in Messages" or "in the app you're using".
- Don't say "type a number": the chip needs at least two numbers and an operator.

## On-screen text overlays

**Safe zone (Messages shots):** main text in the empty Messages area, **y 300 to 760 px** on the 1080x1920 frame.
Keep all text out of the bottom 380 px and the right 140 px. **Editor shot (T7):** y ≈ 990–1090, under the preview card,
so the drag stays visible.
**Style:** unchanged (SF Pro Display or the platform's clean sans, white on a 75% #111214 pill, main text 64–72 px semibold,
labels 34 px regular). Text fades are 4 frames. **Labels that disclose speed or payment fade in before their range starts and
fade out after it ends**, so they're fully opaque for the whole disclosed range.

| # | In | Out | Segment | Main text | Small label (top-right of safe zone) |
|---|---:|----:|---------|-----------|--------------------------------------|
| T1 | 0.00 | 1.80 | S01 open card | *(none; the card says "Typing math on iPhone?")* | |
| T2 | 1.95 | 8.70 | S02 typing | Type the math where you're typing | **Sped up**, fully visible 1.80 → 8.70 |
| T3a | 8.70 | 11.20 | S03 field tap | I tap the message field | *(none, real time)* |
| T3b | 9.25 | 11.20 | S03 chip appears | 99.71 on the keyboard bar | *(none, real time; no arrow)* |
| T4 | 11.65 | 12.77 | S04 chip tapped | Tap it to insert | *(none, real time)* |
| T5 | 12.80 | 15.97 | S05 to S07 | Switch packs: Date & Time | **Sped up** 12.77 → 15.37 · **Paid pack** 12.77 → 18.96 (one continuous label across T5 and T6) |
| T6 | 15.97 | 18.96 | S08 and S09 | Cooking & Baking: ½ in one tap | **Sped up** 15.97 → 17.26 · **Paid pack** (continues) |
| T7 | 19.10 | 22.16 | S10 editor | Drag the comma to the bottom | **Pro** (pill at y ≈ 990–1090, below the preview) |
| T8 | 22.25 | 26.36 | S11 and S12 | Glass and Glass Dark | **Pro** |
| T9 | 26.36 | 29.37 | S13 end card (r2 PNG) | *(none; the card carries NumPad + "Tap the answer on the keyboard bar." + CTA)* | Bottom line, 30 px, y ~1300: "Packs & Pro are in-app purchases" |

T3a and T3b stack vertically (T3a above), and both stay inside y 300–760.

---

## TikTok

> Type the math, tap the answer. NumPad is a calculator keyboard for iPhone. In Messages, I type 84.50*1.18 and tap the message field. I tap 99.71 on the keyboard bar to replace the expression. Switch packs for dates and fractions, or arrange your own layout with Pro.
>
> Typing and menus are sped up in the video. Packs and Pro are in-app purchases.
>
> #NumPad #iPhone #Calculator
>
> https://apps.apple.com/app/id1072547160

## Instagram Reels

> Type the math, tap the answer.
>
> NumPad puts a calculator in your iPhone keyboard. In Messages, I type 84.50*1.18 and tap the message field. I tap 99.71 on the keyboard bar to replace the expression.
>
> Packs change the top row for the job, like Date & Time for today's date or Cooking & Baking for fractions. With Pro you can move keys where you want them and use themes like Glass, in light or dark.
>
> Typing and menus are sped up in the video. Packs and Pro are in-app purchases.
>
> #NumPad #iPhone #Calculator
>
> https://apps.apple.com/app/id1072547160

*(Instagram caption links aren't clickable. Put the same link in the bio or a link sticker when posting.)*

## YouTube Shorts

**Title (43 characters, unchanged):**
> Math right in your iPhone keyboard | NumPad

**Description:**
> NumPad is a calculator keyboard for iPhone. In Messages, I type 84.50*1.18 and tap the message field. I tap 99.71 on the keyboard bar to replace the expression.
>
> Also shown: switching packs (Date & Time, Cooking & Baking), moving keys in the custom keyboard editor (Pro), and the Glass theme in light and dark (Pro).
>
> Typing and menus are sped up in this video. Packs and Pro are in-app purchases.
>
> #NumPad #iPhone #Calculator
>
> https://apps.apple.com/app/id1072547160

## X (optional)

> Here I type 84.50*1.18, then tap the message field. I tap 99.71 on the keyboard bar to insert it.
>
> The date and fraction packs are paid. Pro lets me move the comma key. Typing and parts of pack switching are sped up.
>
> https://apps.apple.com/app/id1072547160

## Character counts (r2, Python `len`, paragraph breaks included)

| Copy | r1 | r2 | Limit |
|---|---:|---:|---:|
| TikTok caption | 384 | **416** | 2,200 |
| Reels caption | 525 | **548** | 2,200 |
| Shorts title / description | 43 / 459 | **43 / 467** | 100 / 5,000 |
| X post (URL = 23) | 223 | **241** | 280 |

---

### Checklist before anyone posts (owner)

- [ ] James has approved the cut, overlays and the caption for that platform.
- [ ] **A new end card PNG** with "Tap the answer on the keyboard bar." exists (suggested name `work/card-end-r2.png`), and the render uses it, not `card-end.png`.
- [ ] The video is the 30s render from `trim-plan-30s-r2.md`, with the "Sped up" and "Paid pack" labels burned in over the full ranges above.
- [ ] The music, if used, comes from a commercial-safe source (see `voiceover-script-r2.md`).
- [ ] At most 3 hashtags. The link is the last line.
- [ ] Add the platform's own "edited / sped up" or AI-content disclosure toggles if they apply. No AI-generated footage is used.
