#!/bin/bash
set -euo pipefail
export PATH="/Users/jamespikover/.grok/bin:/Users/jamespikover/.local/bin:$PATH"
cd /Users/jamespikover/NumPad/.worktrees/mor-158-paywall
exec /Users/jamespikover/.grok/bin/grok \
  --prompt-file /Users/jamespikover/NumPad/.worktrees/mor-158-paywall/GROK_TASK_MOR158.md \
  --always-approve \
  --permission-mode bypassPermissions \
  --no-plan \
  --cwd /Users/jamespikover/NumPad/.worktrees/mor-158-paywall \
  --leader-socket /tmp/grok-mor-158.sock \
  --output-format plain
