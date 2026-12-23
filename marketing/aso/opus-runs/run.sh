#!/bin/zsh
C=~/.local/bin/claude
cd ~/NumPad
TOOLS="Read Write Edit Glob Grep Bash(curl:*) Bash(ffprobe:*) Bash(ls:*) Bash(cat:*)"
D=~/NumPad/marketing/aso/opus-runs
$C -p "$(cat $D/job1-prompt.md)" --model opus --permission-mode acceptEdits --allowedTools ${=TOOLS} --output-format text > $D/job1.log 2>&1 &
P1=$!
sleep 120
$C -p "$(cat $D/job3-prompt.md)" --model opus --permission-mode acceptEdits --allowedTools ${=TOOLS} --output-format text > $D/job3.log 2>&1 &
P3=$!
wait $P1; echo "job1 exit $?" >> $D/status.txt
wait $P3; echo "job3 exit $?" >> $D/status.txt
