**Verdict — revise before recording.** The 13 segments total **29.356 seconds**, within the 28–32 second target. Every source range is in bounds, and all four platforms’ copy fits. The main issues are the end card’s promise that typing a single number produces an answer, captions that skip the field tap seen in this capture, and three voiceover cues that exceed the planned pace.

### Picture and claims

1. **Show both taps.** In clip A, the user types `84.50*1.18`, taps the message field, then taps `99.71` on the keyboard bar to replace the expression. Keep S03 at source 18.700. For T3, show **“I tap the message field”** from timeline 8.70, then add **“99.71 on the keyboard bar”** at 9.25 and hold both through 11.20. Remove the down arrow. For the TikTok, Reels, and Shorts math copy, use **“In Messages, I type 84.50*1.18 and tap the message field. I tap 99.71 on the keyboard bar to replace the expression.”** This describes the recorded take without making the field tap a universal requirement. [Capture notes](/Users/jamespikover/NumPad/marketing/social/2026-11-posts/07-live-math-2-1-1/raw/CAPTURE_NOTES.md:31)
2. **Replace the end-card line** “Type a number, get an answer” with **“Tap the answer on the keyboard bar.”** The original wording is baked into the PNG, so changing the EDL description alone would leave it visible. The 2.1.1 preview requires an expression with at least two operands. [End card](/Users/jamespikover/NumPad/marketing/social/2026-11-posts/07-live-math-2-1-1/work/card-end.png) · [Preview logic](/Users/jamespikover/NumPad/.worktrees/rel-2.1.1-bugfix/NumPad/Libraries/MathPreview.swift:71)
3. **Align disclosures with the footage.** Start T5’s **“Paid pack”** label at 12.77, when the paid Finance pack is already visible, and keep it through T6 at 18.96. Keep **“Sped up”** fully visible throughout 1.80–8.70, 12.77–15.37, and 15.97–17.26. For T7 use **“Move the comma down one slot at a time”** only if separate moves are shown. This take shows one drag, so use **“Drag the comma to the bottom”** with the **Pro** label. Place that overlay below the editor preview so it leaves the drag visible. For T8 use **“Glass and Glass Dark”** with **Pro**. The selected footage supports the date and `½` inserts. It makes no converter or Siri claim. [Overlay cues](/Users/jamespikover/NumPad/marketing/social/2026-11-posts/07-live-math-2-1-1/captions-30s.md:34) · [Editor and theme captures](/Users/jamespikover/NumPad/marketing/social/2026-11-posts/07-live-math-2-1-1/raw/CAPTURE_NOTES.md:45)

### Voiceover

The **74-word count is correct**. It averages 151 words per minute across the cut, but V1 requires **214 wpm**, V3 **229 wpm**, and V4 **313 wpm**. V6 and V7 also slightly exceed the stated 2.8 words per second. These edits yield **64 words**, with every cue at or below that ceiling. Apply them to both the cue table and the talent read-through. [Voiceover script](/Users/jamespikover/NumPad/marketing/social/2026-11-posts/07-live-math-2-1-1/voiceover-script.md:10)

| Cue | Timeline | Exact edit |
|---|---|---|
| V1 | 0.10–1.70 | “Math in a message?” |
| V2 | 2.00–7.90 | Change “Type the sum” to “Type the expression.” The example is multiplication. |
| V3 | 8.30–9.80 | “I tap the field.” |
| V4 | 9.83–12.73 | “Tap the keyboard bar’s answer to insert it.” |
| V6 | 16.10–18.80 | “Cooking and Baking inserts one half.” |
| V7 | 19.10–21.90 | “With Pro, I drag the comma down.” |
| V8 | 22.30–26.10 | “Pro includes Glass and Glass Dark.” |

Keep V5 and V9 as written. In the music notes, delete **“two key taps per beat.”** The listed tap times work out to about **0.8 taps per beat** at 102 BPM.

### Source bounds and frame accuracy

`ffprobe` confirmed the latest requested out point fits each source. Values below are **out point / clip duration**, in seconds: A **23.767 / 24.767**, B **25.600 / 26.633**, D **5.000 / 6.033**, Glass **2.600 / 5.833**, and Glass Dark **3.100 / 6.033**. Both cards exist at 1080×1920. B stops at 8.200 before the excluded navigation and resumes on Cooking & Baking. Clip C is unused.

Two rounded timestamps change which frame the reference filter selects. For S04 use `trim=start_frame=666:end_frame=713`. For S08 use `trim=start_frame=659:end_frame=717`. The current S04 includes the first frame of the final hold, and S08 starts one frame after the first full Cooking frame. With the intended frame counts, the target is **881 frames, or 29.367 seconds at 30 fps**. Delete the 27.26-second fallback from this brief. In S10, correct “0.6s of lead-in” to **“1.5s of lead-in”** for the change from 0.30 to 1.80. [Trim plan](/Users/jamespikover/NumPad/marketing/social/2026-11-posts/07-live-math-2-1-1/trim-plan-30s.md:41)

### Platform limits

Counts include the existing links, hashtags, and paragraph breaks.

| Draft copy | Count / limit |
|---|---:|
| TikTok caption | **384 / 2,200** under the documented [TikTok Direct Post limit](https://developers.tiktok.com/docs/en/content-posting-api-reference-direct-post) |
| Reels caption | **525 / 2,200** under [Meta’s caption limit](https://developers.facebook.com/documentation/instagram-platform/instagram-graph-api/reference/ig-user/media) |
| Shorts title and description | **43 / 100** and **459 / 5,000** under [YouTube’s limits](https://support.google.com/youtubecreatorstudio/answer/57404?hl=en-GB) |
| X post | **223 / 280**, counting the URL as 23 under [X’s counting rules](https://docs.x.com/fundamentals/counting-characters) |

**Replace the X body** with the following two paragraphs, then retain the existing URL as the final paragraph. The result is **241/280** and discloses both paid packs and sped-up navigation.

> Here I type 84.50*1.18, then tap the message field. I tap 99.71 on the keyboard bar to insert it.
>
> The date and fraction packs are paid. Pro lets me move the comma key. Typing and parts of pack switching are sped up.