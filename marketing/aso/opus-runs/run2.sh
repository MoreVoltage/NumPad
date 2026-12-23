#!/bin/zsh
D=~/NumPad/marketing/aso/opus-runs; S=~/NumPad/marketing/social/2026-11-posts/07-live-math-2-1-1
C=~/.local/bin/claude
TOOLS="Read Write Edit Glob Grep Bash(curl:*) Bash(ffprobe:*) Bash(ls:*) Bash(cat:*) Bash(mkdir:*)"
mkdir -p ~/NumPad/marketing/reviews ~/NumPad/marketing/aso/description-v2.1.2-locales
cd ~/NumPad
CODEX_HOME=~/.codex-jessie-ann codex exec -m gpt-6.2-astra --sandbox read-only --skip-git-repo-check -C ~/NumPad -o ~/NumPad/marketing/aso/description-v2.1.2-review-astra.md "$(cat $D/r1-astra-desc-review.md)" > $D/r1.log 2>&1 &
P1=$!; sleep 60
CODEX_HOME=~/.codex-morevoltage codex exec -m gpt-6.2-astra --sandbox read-only --skip-git-repo-check -C ~/NumPad -o $S/review-astra-30s.md "$(cat $D/r2-astra-video-review.md)" > $D/r2.log 2>&1 &
P2=$!; sleep 90
$C -p "$(cat $D/o1-locales.md)" --model opus --permission-mode acceptEdits --allowedTools ${=TOOLS} > $D/o1.log 2>&1 &
P3=$!; sleep 120
$C -p "$(cat $D/o2-review-replies.md)" --model opus --permission-mode acceptEdits --allowedTools ${=TOOLS} > $D/o2.log 2>&1 &
P4=$!; sleep 120
$C -p "$(cat $D/o3-keywords.md)" --model opus --permission-mode acceptEdits --allowedTools ${=TOOLS} > $D/o3.log 2>&1 &
P5=$!
for p n in $P1 r1 $P2 r2 $P3 o1 $P4 o2 $P5 o3; do wait $p; echo "$n exit $?" >> $D/status2.txt; done
