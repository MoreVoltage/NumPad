#!/bin/bash
set -euo pipefail
export PATH="/Users/jamespikover/.grok/bin:/Users/jamespikover/.local/bin:$PATH"
cd /Users/jamespikover/NumPad/.worktrees/ipad-app-store-shots
exec /Users/jamespikover/.grok/bin/grok \
  --prompt-file /Users/jamespikover/NumPad/.worktrees/ipad-app-store-shots/GROK_TASK_IPAD_SHOTS.md \
  --always-approve \
  --permission-mode bypassPermissions \
  --no-plan \
  --cwd /Users/jamespikover/NumPad/.worktrees/ipad-app-store-shots \
  --leader-socket /tmp/grok-ipad-shots.sock \
  --output-format plain
