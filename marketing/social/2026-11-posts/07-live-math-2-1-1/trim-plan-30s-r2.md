# 07 Live Math 2.1.1: 30s trim plan (EDL), r2

**Status:** DRAFT plan only. Nothing rendered, posted, scheduled or uploaded.
**Revises:** `trim-plan-30s.md`, applying `review-astra-30s.md`. The raw-event table and the rationale for each cut are unchanged.
See r1 for both. This file restates the full EDL so it can be used on its own.
**Target:** **881 frames = 29.367s** at 30 fps (28 to 32s window). 1080x1920, H.264 yuv420p.

## Astra edits: applied / rejected

| # | Astra edit | Decision | Check |
|---|---|---|---|
| 1 | S04 → `trim=start_frame=666:end_frame=713` | **Applied** | 22.200×30 = 666. 23.767×30 = 713.01, so time-based `trim=…:23.767` keeps frame 713 (pts 23.7667). That's the first frame of the final-frame hold (r1 raw table: "Final-frame hold begins 23.77"). end_frame=713 excludes it. 47 frames = 1.567s, as intended. |
| 2 | S08 → `trim=start_frame=659:end_frame=717` | **Applied** | 21.967×30 = 659.01, so time-based `trim=21.967:` drops frame 659 (pts 21.9667) and starts on 660. r1's raw table puts the Cooking keyboard's arrival at 21.93–21.97, which makes 659 the first full frame. 23.900×30 = 717. 58 frames at 1.5x ≈ 39 output frames. Checked arithmetically against the r1 timings, not by re-probing the pixels. |
| 3 | Total = 881 frames / 29.367s; delete the 27.26s fallback | **Applied** | Frame sum below = 881. None of the four target platforms needs a sub-28s cut, and the fallback (dropping S11) would have removed the light Glass shot that T8/V8 name. |
| 4 | S10: "0.6s of lead-in" → "1.5s of lead-in" | **Applied** | The draft took D from 0.30. This cut starts at 1.80, so 1.80 − 0.30 = 1.50. |
| 5 | End card: replace "Type a number, get an answer." with "Tap the answer on the keyboard bar." | **Applied** | `MathPreview.swift:69-78` (two-operand minimum). ⚠ The text is baked into `work/card-end.png`. S13 now points at **`work/card-end-r2.png`, which doesn't exist yet**. It needs to be made (same 1080x1920 layout, one line changed) before rendering. No image was created in this pass. |

## Edit decision list

| # | Source | In | Out | Speed | Frames out | Timeline (s) | On screen |
|---|--------|---:|----:|------:|-----------:|--------------|-----------|
| S01 | `work/card-open.png` | still | still | n/a | 54 | 0.000 to 1.800 | "Typing math on iPhone?" |
| S02 | `raw/A-live-math-chip.mp4` | 2.900 | 16.700 | 2.0x | 207 | 1.800 to 8.700 | All 10 keystrokes of 84.50*1.18 (sped up) |
| S03 | `raw/A-live-math-chip.mp4` | 18.700 | 21.200 | 1.0x | 75 | 8.700 to 11.200 | **Field tap (~8.93)**, then the chip appears (~9.25) and holds |
| S04 | `raw/A-live-math-chip.mp4` | **frame 666** | **frame 713 (excl.)** | 1.0x | 47 | 11.200 to 12.767 | Tap chip (~11.70), "99.71" replaces the expression |
| S05 | `raw/B-pack-switch.mp4` | 1.800 | 3.400 | 1.5x | 32 | 12.767 to 13.833 | Finance keyboard → pack picker opens and scrolls (sped up, paid pack) |
| S06 | `raw/B-pack-switch.mp4` | 5.300 | 7.600 | 1.5x | 46 | 13.833 to 15.367 | Date & Time picked, keyboard swaps (sped up) |
| S07 | `raw/B-pack-switch.mp4` | 7.600 | 8.200 | 1.0x | 18 | 15.367 to 15.967 | Date key inserts "Nov 10, 2026". **Hard stop at 8.20** |
| S08 | `raw/B-pack-switch.mp4` | **frame 659** | **frame 717 (excl.)** | 1.5x | 39 | 15.967 to 17.267 | Cooking & Baking keyboard (sped up) |
| S09 | `raw/B-pack-switch.mp4` | 23.900 | 25.600 | 1.0x | 51 | 17.267 to 18.967 | "½" inserted (~17.37), held |
| S10 | `raw/D-custom-editor.mp4` | 1.800 | 5.000 | 1.0x | 96 | 18.967 to 22.167 | Editor: lift, drag, drop comma. Cuts **1.5s of lead-in** (draft 0.3 to 1.8) and the final hold |
| S11 | `raw/E-glass-light.mp4` | 0.500 | 2.600 | 1.0x | 63 | 22.167 to 24.267 | Glass, light |
| S12 | `raw/E-glass-dark.mp4` | 1.000 | 3.100 | 1.0x | 63 | 24.267 to 26.367 | Glass Dark (starts after the 0.53–0.97 material settle) |
| S13 | **`work/card-end-r2.png`** (to be made) | still | still | n/a | 90 | 26.367 to 29.367 | "NumPad / **Tap the answer on the keyboard bar.** / Calculator Keyboard · App Store" |

**Total: 881 frames = 29.367s.** The S08 frame snap moves everything after S08 later by about 1/3 frame (≈0.01s) compared with r1.
Overlay and VO cue times in the r2 captions/VO files are within ±1 frame of these and need no change.

## Honesty notes for the editor (unchanged from r1, plus the end card)

- The result chip sits **on the keyboard bar**. No arrow, zoom or label that suggests it floats over the cursor. (r2 overlays drop the ↓ arrow entirely.)
- **Extra field tap:** keep it. Don't cut S03 any earlier than 18.70. The r2 overlays and VO now name the tap.
- **Speed disclosure:** S02, S05, S06 and S08 are sped up. Their "Sped up" labels must be fully opaque across 1.80–8.70, 12.77–15.37 and 15.97–17.27.
- **No converter:** don't use B 8.23 to 21.93, or anything from `raw/C-*`.
- **Paid content:** Finance, Date & Time and Cooking & Baking are paid packs. "Paid pack" runs 12.77–18.97. The editor and Glass are Pro.
- **End card:** don't render with `card-end.png`. Its "Type a number, get an answer." line is wrong for 2.1.1 (a bare number shows no chip).
- The shipped "What's New" chip shows in A and B. Don't paint it out.

## ffmpeg-ready segment table

```
seg|input|type|in|out|speed|frames_out
S01|work/card-open.png|still|-|-|1|54
S02|raw/A-live-math-chip.mp4|video|2.900|16.700|2.0|207
S03|raw/A-live-math-chip.mp4|video|18.700|21.200|1.0|75
S04|raw/A-live-math-chip.mp4|video|f666|f713|1.0|47
S05|raw/B-pack-switch.mp4|video|1.800|3.400|1.5|32
S06|raw/B-pack-switch.mp4|video|5.300|7.600|1.5|46
S07|raw/B-pack-switch.mp4|video|7.600|8.200|1.0|18
S08|raw/B-pack-switch.mp4|video|f659|f717|1.5|39
S09|raw/B-pack-switch.mp4|video|23.900|25.600|1.0|51
S10|raw/D-custom-editor.mp4|video|1.800|5.000|1.0|96
S11|raw/E-glass-light.mp4|video|0.500|2.600|1.0|63
S12|raw/E-glass-dark.mp4|video|1.000|3.100|1.0|63
S13|work/card-end-r2.png|still|-|-|1|90
```

### Reference filtergraph (NOT RUN; for whoever renders after approval)

This changes only S04, S08 and the S13 input compared with r1. The output name is new and doesn't overwrite anything.

```bash
ffmpeg -n \
  -loop 1 -framerate 30 -t 1.8 -i work/card-open.png \
  -i raw/A-live-math-chip.mp4 \
  -i raw/B-pack-switch.mp4 \
  -i raw/D-custom-editor.mp4 \
  -i raw/E-glass-light.mp4 \
  -i raw/E-glass-dark.mp4 \
  -loop 1 -framerate 30 -t 3.0 -i work/card-end-r2.png \
  -filter_complex "
  [0:v]fps=30,format=yuv420p,setsar=1,setpts=PTS-STARTPTS[s01];
  [1:v]trim=2.900:16.700,setpts=(PTS-STARTPTS)/2.0,fps=30[s02];
  [1:v]trim=18.700:21.200,setpts=PTS-STARTPTS[s03];
  [1:v]trim=start_frame=666:end_frame=713,setpts=PTS-STARTPTS[s04];
  [2:v]trim=1.800:3.400,setpts=(PTS-STARTPTS)/1.5,fps=30[s05];
  [2:v]trim=5.300:7.600,setpts=(PTS-STARTPTS)/1.5,fps=30[s06];
  [2:v]trim=7.600:8.200,setpts=PTS-STARTPTS[s07];
  [2:v]trim=start_frame=659:end_frame=717,setpts=(PTS-STARTPTS)/1.5,fps=30[s08];
  [2:v]trim=23.900:25.600,setpts=PTS-STARTPTS[s09];
  [3:v]trim=1.800:5.000,setpts=PTS-STARTPTS[s10];
  [4:v]trim=0.500:2.600,setpts=PTS-STARTPTS[s11];
  [5:v]trim=1.000:3.100,setpts=PTS-STARTPTS[s12];
  [6:v]fps=30,format=yuv420p,setsar=1,setpts=PTS-STARTPTS[s13];
  [s01][s02][s03][s04][s05][s06][s07][s08][s09][s10][s11][s12][s13]concat=n=13:v=1:a=0,format=yuv420p[v]" \
  -map "[v]" -r 30 -c:v libx264 -crf 18 -pix_fmt yuv420p -movflags +faststart \
  live-math-2-1-1-30s-r2.mp4
```

After rendering, check that `ffprobe -count_frames` reports 881 (±1 from the 1.5x/2x `fps` rounding). Add `setsar=1` to every branch if `concat`
complains. Overlays from `captions-30s-r2.md` go on in a second pass.
