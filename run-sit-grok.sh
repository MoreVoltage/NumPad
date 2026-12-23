#!/bin/bash
set -euo pipefail
export DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer
export PATH="/Users/jamespikover/.grok/bin:/Users/jamespikover/.local/bin:$PATH"
cd /Users/jamespikover/NumPad/.worktrees/rel-2.0.3
exec /Users/jamespikover/.grok/bin/grok \
  --prompt-file /Users/jamespikover/NumPad/.worktrees/rel-2.0.3/GROK_TASK_SIT_203.md \
  --always-approve \
  --permission-mode bypassPermissions \
  --no-plan \
  --cwd /Users/jamespikover/NumPad/.worktrees/rel-2.0.3 \
  --leader-socket /tmp/grok-203-sit.sock \
  --output-format plain
