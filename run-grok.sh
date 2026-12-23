#!/bin/bash
set -euo pipefail
export PATH="/Users/jamespikover/.grok/bin:/Users/jamespikover/.local/bin:$PATH"
cd /Users/jamespikover/NumPad/.worktrees/mor-161-preview
exec /Users/jamespikover/.grok/bin/grok \
  --prompt-file /Users/jamespikover/NumPad/.worktrees/mor-161-preview/GROK_TASK_MOR161.md \
  --always-approve \
  --permission-mode bypassPermissions \
  --no-plan \
  --cwd /Users/jamespikover/NumPad/.worktrees/mor-161-preview \
  --leader-socket /tmp/grok-mor-161.sock \
  --output-format plain
