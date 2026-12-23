# 07 Live Math 2.1.1: 30s trim plan (EDL)

**Status:** DRAFT plan only. Nothing rendered, posted, scheduled or uploaded.
**Source cut:** `live-math-2-1-1-draft.mp4`, 41.57s (ffprobe). **Target:** 29.36s (28 to 32s window).
**Output spec:** 1080x1920, 30 fps, H.264 yuv420p, matches `raw/*.mp4` and `work/card-*.png` (both 1080x1920).
**Clip C (converter) stays out on purpose.** Nothing in this plan uses B 8.2 to 21.9, which is where the
Units, Math, long-press "=" and Convert overlay footage sits.

## How the in/out points were found

All times come from ffprobe on the raw MP4s (scene-change `select` plus `signalstats` brightness on
the text field and the chip area). Raw MP4s include a 0.5s first-frame hold and a 1s last-frame hold
(see `raw/CAPTURE_NOTES.md`). Every in/out point sits on a 30 fps frame boundary.

| Clip | Raw event | Raw time (s) |
|------|-----------|--------------|
| A | Keystrokes "84.50*1.18" (10 taps) | 3.17, 4.90, 6.33, 7.77, 9.20, 10.67, 12.07, 13.50, 14.93, 16.37 |
| A | Idle (cursor blink only) | 16.50 to 18.90 |
| A | Extra tap on message field (see honesty note) | ~18.93 |
| A | Result chip "= 99.71" appears on keyboard bar, upper-right | 19.20 to 19.40 |
| A | Chip held, static | 19.40 to 22.70 |
| A | Chip tapped, field becomes "99.71" | 22.70 to 22.80 |
| A | Final-frame hold begins | 23.77 |
| B | Pack picker opens (from Finance) | 2.03 |
| B | List scroll settles; static | 3.33 to 5.60 |
| B | Date & Time selected, keyboard swaps | 5.60 |
| B | Date key inserts "Nov 10, 2026" | 7.67 |
| B | Pack key pressed again (start of excluded section) | 8.23 |
| B | Cooking & Baking keyboard appears | 21.93 to 21.97 |
| B | "½" inserted | 24.00 |
| D | Long-press lifts comma | 2.50 |
| D | Drag | 3.30 to 3.87 |
| D | Drop, settle (order: period, Space, comma) | 4.10 to 4.30 |
| E-light | Fully static after the hold | n/a |
| E-dark | Material settle at start | 0.53 to 0.97 |

## Edit decision list

| # | Source | In (s) | Out (s) | Speed | Out dur (s) | Timeline (s) | What's on screen | Why this cut |
|---|--------|-------:|--------:|------:|------------:|--------------|------------------|--------------|
| S01 | `work/card-open.png` | still | still | n/a | 1.800 | 0.000 to 1.800 | "Typing math on iPhone?" | Same hook as the draft. 1.8s is long enough to read and short enough to keep people watching. |
| S02 | `raw/A-live-math-chip.mp4` | 2.900 | 16.700 | 2.0x | 6.900 | 1.800 to 8.700 | All 10 keystrokes of 84.50*1.18 | Same 2x as the draft so every key stays legible. Starts 0.27s before the first tap (draft started at 2.5). Ends just after the last key, dropping the idle 16.5 to 18.9 that the draft kept at 2x. Sped up, so it gets a disclosure label. |
| S03 | `raw/A-live-math-chip.mp4` | 18.700 | 21.200 | 1.0x | 2.500 | 8.700 to 11.200 | Field tap, then the chip appears on the keyboard bar and holds | Real time. **Keeps the extra field tap (~8.93 on the timeline)** so the edit doesn't make the chip look triggered by typing alone. The jump from 16.7 to 18.7 crosses static frames, so it reads as continuous. Chip on screen from ~9.25. |
| S04 | `raw/A-live-math-chip.mp4` | 22.200 | 23.767 | 1.0x | 1.567 | 11.200 to 12.767 | Tap chip, "99.71" replaces the expression | Real time. Drops 1.0s of the 3.3s static chip hold. Tap at ~11.70, result held for ~1s. Ends before the final-frame hold. |
| S05 | `raw/B-pack-switch.mp4` | 1.800 | 3.400 | 1.5x | 1.067 | 12.767 to 13.833 | Pack key, then the picker opens and scrolls | Same 1.5x as the draft. Starts 0.23s before the picker opens. |
| S06 | `raw/B-pack-switch.mp4` | 5.300 | 7.600 | 1.5x | 1.533 | 13.833 to 15.367 | Date & Time picked, keyboard swaps | Cuts 1.9s of static picker (3.4 to 5.3, verified no change apart from cursor blink). Selection at ~14.03. |
| S07 | `raw/B-pack-switch.mp4` | 7.600 | 8.200 | 1.0x | 0.600 | 15.367 to 15.967 | Date key inserts "Nov 10, 2026" | Real time so the insert is readable. **Hard stop at 8.20**, before the pack key press at 8.23 that leads into the excluded Units, Math and Convert footage. |
| S08 | `raw/B-pack-switch.mp4` | 21.967 | 23.900 | 1.5x | ~1.289 (39 fr) | 15.967 to 17.256 | Cooking & Baking keyboard on screen | Starts on the first full Cooking frame, which skips the picker and the Math/Convert context behind it. The 1.5x speed shortens the wait before the tap. |
| S09 | `raw/B-pack-switch.mp4` | 23.900 | 25.600 | 1.0x | 1.700 | 17.256 to 18.956 | "½" inserted, held | Real time. Insert at ~17.36. Replaces the draft's 4.3s at 1x, most of which was a hold. |
| S10 | `raw/D-custom-editor.mp4` | 1.800 | 5.000 | 1.0x | 3.200 | 18.956 to 22.156 | Custom Keyboard editor: lift, drag, drop comma | Real time; the drag is the point of the shot. Lift ~19.66, drop ~21.26 to 21.46. Cuts 0.6s of lead-in (draft 0.3 to 1.8) and the final-frame hold. |
| S11 | `raw/E-glass-light.mp4` | 0.500 | 2.600 | 1.0x | 2.100 | 22.156 to 24.256 | Glass, light appearance | Static theme shot. 2.1s is long enough to register (draft had 4.0). |
| S12 | `raw/E-glass-dark.mp4` | 1.000 | 3.100 | 1.0x | 2.100 | 24.256 to 26.356 | Glass Dark | Starts at 1.0, after the material settle at 0.53 to 0.97, so the cut lands on a clean frame. 2.1s (draft had 4.0). |
| S13 | `work/card-end.png` | still | still | n/a | 3.000 | 26.356 to 29.356 | "NumPad / Type a number, get an answer. / Calculator Keyboard · App Store" | Lengthened from 2.5s to 3.0s so the CTA and the VO sign-off have room. |

**Total: 29.356s** (about 881 frames at 30 fps). Rounding at the speed-changed segments can move this by ±2 frames.

### Where the 12.2s came from (draft 41.57s to 29.36s)

| Segment | Draft (s) | Trim (s) | Saved (s) |
|---------|----------:|---------:|----------:|
| Open card | 1.80 | 1.80 | 0.00 |
| A (typing, chip, insert) | 14.05 | 10.97 | 3.08 |
| B (Date & Time, Cooking) | 9.97 | 6.19 | 3.78 |
| D (editor) | 5.20 | 3.20 | 2.00 |
| E-light | 4.00 | 2.10 | 1.90 |
| E-dark | 4.00 | 2.10 | 1.90 |
| End card | 2.50 | 3.00 | -0.50 |
| **Total** | **41.52** | **29.36** | **12.16** |

(Draft segment sum is 41.52s; ffprobe container duration is 41.57s.)

We kept all three feature beats: live math, packs and the custom layout. Instead of dropping the Glass
or editor shots as `captions.md` suggested, we cut dead time inside every shot.
**Fallback if a platform needs it under 28s:** drop S11 (Glass light) and keep S12. That gives 27.26s.

## Honesty notes for the editor

- **The result chip sits on the keyboard bar** (upper-right, under the message field). Don't add any
  arrow, zoom or label that suggests it floats over the cursor.
- **Extra field tap:** in this simulator run the chip appeared only after a tap on the message field
  (`CAPTURE_NOTES.md`). S03 keeps that tap. Don't cut S03 any earlier than 18.70.
- **Speed disclosure:** S02 (2x), S05, S06 and S08 (1.5x) are sped up. The overlays in
  `captions-30s.md` put a "Sped up" label over those exact ranges. All chip, insert and drag moments
  are at 1x.
- **No converter:** don't use B 8.23 to 21.93 or anything from `raw/C-*`.
- **Paid content:** Date & Time and Cooking & Baking are paid packs. The custom keyboard editor and Glass are Pro.
  This footage came from a DEBUG Pro entitlement (`CAPTURE_NOTES.md`). The overlays label them.
- The shipped "What's New" chip at the keyboard's upper-left shows in A and B. It was not removed.
  Don't paint it out.

## ffmpeg-ready segment table

Pipe-separated, one row per segment. `speed` maps to `setpts=(PTS-STARTPTS)/speed`. Stills use
`-loop 1 -t <dur>`. Paths are relative to this folder.

```
seg|input|type|in|out|speed|dur_out
S01|work/card-open.png|still|-|-|1|1.800
S02|raw/A-live-math-chip.mp4|video|2.900|16.700|2.0|6.900
S03|raw/A-live-math-chip.mp4|video|18.700|21.200|1.0|2.500
S04|raw/A-live-math-chip.mp4|video|22.200|23.767|1.0|1.567
S05|raw/B-pack-switch.mp4|video|1.800|3.400|1.5|1.067
S06|raw/B-pack-switch.mp4|video|5.300|7.600|1.5|1.533
S07|raw/B-pack-switch.mp4|video|7.600|8.200|1.0|0.600
S08|raw/B-pack-switch.mp4|video|21.967|23.900|1.5|1.289
S09|raw/B-pack-switch.mp4|video|23.900|25.600|1.0|1.700
S10|raw/D-custom-editor.mp4|video|1.800|5.000|1.0|3.200
S11|raw/E-glass-light.mp4|video|0.500|2.600|1.0|2.100
S12|raw/E-glass-dark.mp4|video|1.000|3.100|1.0|2.100
S13|work/card-end.png|still|-|-|1|3.000
```

### Reference filtergraph (NOT RUN; for whoever renders after approval)

This builds everything in one pass with frame-accurate `trim`, so input seeking doesn't matter. The output name is new
and doesn't overwrite the draft.

```bash
ffmpeg -n \
  -loop 1 -framerate 30 -t 1.8 -i work/card-open.png \
  -i raw/A-live-math-chip.mp4 \
  -i raw/B-pack-switch.mp4 \
  -i raw/D-custom-editor.mp4 \
  -i raw/E-glass-light.mp4 \
  -i raw/E-glass-dark.mp4 \
  -loop 1 -framerate 30 -t 3.0 -i work/card-end.png \
  -filter_complex "
  [0:v]fps=30,format=yuv420p,setsar=1,setpts=PTS-STARTPTS[s01];
  [1:v]trim=2.900:16.700,setpts=(PTS-STARTPTS)/2.0,fps=30[s02];
  [1:v]trim=18.700:21.200,setpts=PTS-STARTPTS[s03];
  [1:v]trim=22.200:23.767,setpts=PTS-STARTPTS[s04];
  [2:v]trim=1.800:3.400,setpts=(PTS-STARTPTS)/1.5,fps=30[s05];
  [2:v]trim=5.300:7.600,setpts=(PTS-STARTPTS)/1.5,fps=30[s06];
  [2:v]trim=7.600:8.200,setpts=PTS-STARTPTS[s07];
  [2:v]trim=21.967:23.900,setpts=(PTS-STARTPTS)/1.5,fps=30[s08];
  [2:v]trim=23.900:25.600,setpts=PTS-STARTPTS[s09];
  [3:v]trim=1.800:5.000,setpts=PTS-STARTPTS[s10];
  [4:v]trim=0.500:2.600,setpts=PTS-STARTPTS[s11];
  [5:v]trim=1.000:3.100,setpts=PTS-STARTPTS[s12];
  [6:v]fps=30,format=yuv420p,setsar=1,setpts=PTS-STARTPTS[s13];
  [s01][s02][s03][s04][s05][s06][s07][s08][s09][s10][s11][s12][s13]concat=n=13:v=1:a=0,format=yuv420p[v]" \
  -map "[v]" -r 30 -c:v libx264 -crf 18 -pix_fmt yuv420p -movflags +faststart \
  live-math-2-1-1-30s-v1.mp4
```

The raw clips use 1:1 SAR, as the 1080x1920 card PNGs do. If `concat` complains about SAR, add `setsar=1`
to every branch. Text overlays from `captions-30s.md` go on afterwards, either in the platform editor
or as a second `drawtext` pass.
