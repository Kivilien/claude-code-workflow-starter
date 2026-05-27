#!/bin/bash
# PreCompact hook: save context summary before Claude compresses conversation
# Writes STATUS.md so context can be recovered after compaction

STATUS_FILE="STATUS.md"

# Find project root by looking for existing STATUS.md or .git
if [ -f "$STATUS_FILE" ]; then
    TARGET="$STATUS_FILE"
elif [ -f ".git" ] || [ -d ".git" ]; then
    TARGET="$STATUS_FILE"
else
    # No project indicators, write to home
    TARGET="$HOME/.claude/last-compact-status.md"
fi

cat >> "$TARGET" << 'STATUS_EOF'

### 上下文压缩 — $(date '+%Y-%m-%d %H:%M')
- 压缩前状态: 会话上下文达到阈值，自动压缩
- 恢复锚点: 阅读上方最近的会话交接了解当前任务
- 下一步: 从 STATUS.md 最近的交接条目恢复上下文
STATUS_EOF

echo "[PreCompact] Status saved to $TARGET"
exit 0
