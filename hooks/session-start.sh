#!/usr/bin/env bash
set -euo pipefail

INPUT=$(cat)

HANDOFF="$HOME/.claude/session-handoff.md"
RAW_DIR="$HOME/Documents/Obsidian Vault/raw"
VAULT_DIR="$HOME/Documents/Obsidian Vault"
KNOWLEDGE_MAP="$VAULT_DIR/.claude/knowledge-map.md"
STATUS_FILE="STATUS.md"
CURRENT_DIR=$(echo "$INPUT" | python3 -c "import sys,json; print(json.load(sys.stdin).get('cwd',''))" 2>/dev/null || pwd)
LOG_DIR="$HOME/.claude/hook-logs"
mkdir -p "$LOG_DIR"

echo "[$(date '+%Y-%m-%d %H:%M:%S')] SessionStart hook triggered" >> "$LOG_DIR/context.log"

# 0. Load knowledge map (FIRST - principles before context)
if [ -f "$KNOWLEDGE_MAP" ]; then
  echo "## 知识原则 (来自 Vault Knowledge Map)"
  echo ""
  python3 - "$KNOWLEDGE_MAP" << 'PYEOF'
import sys, re

with open(sys.argv[1]) as f:
    content = f.read()

lines = content.split('\n')
printed = 0
for line in lines:
    stripped = line.strip()
    if stripped.startswith('|') and re.match(r'\|\s*\d+\s*\|', stripped):
        if not stripped.startswith('| #'):
            print(stripped)
            printed += 1
            if printed >= 19:
                break

print("")
PYEOF
  PRINCIPLE_COUNT=$(python3 -c "
count = 0
import re
for line in open('$KNOWLEDGE_MAP'):
    if line.strip().startswith('|') and re.match(r'\|\s*\d+\s*\|', line.strip()):
        count += 1
print(count)
")
  echo "> 完整知识地图: $KNOWLEDGE_MAP ($PRINCIPLE_COUNT 条原则)"
  echo ""
fi

# 1. Restore from session handoff
if [ -f "$HANDOFF" ]; then
  # Check if handoff is recent (within 24 hours)
  if [ "$(uname)" = "Darwin" ]; then
    FILE_AGE=$(($(date +%s) - $(stat -f %m "$HANDOFF" 2>/dev/null || echo 0)))
  else
    FILE_AGE=$(($(date +%s) - $(stat -c %Y "$HANDOFF" 2>/dev/null || echo 0)))
  fi

  if [ "$FILE_AGE" -lt 86400 ]; then
    echo "## 会话恢复 — 上次工作上下文"
    echo ""
    # Show last 3 handoff entries
    python3 << PYEOF
import re
with open("$HANDOFF") as f:
    content = f.read()
# Split by session headers
entries = re.split(r'(?=### )', content)
for entry in entries[-3:]:
    lines = entry.strip().split('\n')
    for line in lines[:8]:  # first 8 lines per entry
        print(line)
    print()
PYEOF
    echo "---"
    echo ""
  fi
fi

# 2. Check for unprocessed raw files
if [ -d "$RAW_DIR" ]; then
  UNPROCESSED=$(find "$RAW_DIR" -maxdepth 1 -type f -name "*.md" -newer "$RAW_DIR/../.claude/last-ingest" 2>/dev/null | head -5)
  if [ -n "$UNPROCESSED" ]; then
    echo "## 未处理的参考文件"
    echo "$UNPROCESSED" | while read -r f; do
      echo "- $(basename "$f")"
    done
    echo ""
  fi
fi

# 3. Check project STATUS.md
if [ -f "$CURRENT_DIR/$STATUS_FILE" ]; then
  echo "## 项目状态 (来自 STATUS.md)"
  echo '```'
  tail -30 "$CURRENT_DIR/$STATUS_FILE" 2>/dev/null || true
  echo '```'
  echo ""
fi

# 4. Hook health check
SETTINGS="$HOME/.claude/settings.json"
HOOK_DIR="$HOME/.claude/hooks"

if [ -f "$SETTINGS" ]; then
  export SETTINGS_PATH="$SETTINGS"
  export HOOK_DIR="$HOOK_DIR"

  HOOK_CHECK=$(python3 << PYEOF
import json, os

settings_path = os.environ.get('SETTINGS_PATH', '')
hook_dir = os.environ.get('HOOK_DIR', '')

try:
    with open(settings_path) as f:
        s = json.load(f)
    hooks = s.get('hooks', {})

    issues = []
    for event, handlers in hooks.items():
        for h in handlers:
            cmd = h.get('command', '')
            if not cmd:
                continue
            if not os.path.exists(cmd):
                issues.append(f"MISSING: [{event}] {os.path.basename(cmd)} (文件不存在)")
            elif not os.access(cmd, os.X_OK):
                issues.append(f"PERM: [{event}] {os.path.basename(cmd)} (不可执行)")

    if issues:
        for i in issues:
            print(i)
except Exception as e:
    print(f"CONFIG_ERROR: 无法解析 settings.json: {e}")
PYEOF
)

  if [ -n "$HOOK_CHECK" ]; then
    echo "## Hook 健康检查"
    echo "$HOOK_CHECK" | while read -r line; do
      echo "- ⚠️ $line"
    done
    echo ""
  fi
fi

# 5. Auto-create daily note (vault only)
DAILY_DIR="$VAULT_DIR/daily"
DAILY_FILE="$DAILY_DIR/$(date '+%Y-%m-%d').md"
if [ -d "$VAULT_DIR" ] && [ ! -f "$DAILY_FILE" ]; then
  mkdir -p "$DAILY_DIR"
  cat > "$DAILY_FILE" << DAYEOF
# $(date '+%Y-%m-%d')

## 待办
-

## 日记

DAYEOF
  echo "[$(date '+%Y-%m-%d %H:%M:%S')] Created daily note: $DAILY_FILE" >> "$LOG_DIR/context.log"
fi

# 6. Log rotation (keep last 1000 lines for logs, 5000 for jsonl)
for log in "$LOG_DIR"/*.log; do
  [ -f "$log" ] || continue
  LINES=$(wc -l < "$log" 2>/dev/null || echo 0)
  if [ "$LINES" -gt 1000 ]; then
    tail -1000 "$log" > "$log.tmp" && mv "$log.tmp" "$log"
  fi
done
for jsonl in "$LOG_DIR"/*.jsonl; do
  [ -f "$jsonl" ] || continue
  LINES=$(wc -l < "$jsonl" 2>/dev/null || echo 0)
  if [ "$LINES" -gt 5000 ]; then
    tail -5000 "$jsonl" > "$jsonl.tmp" && mv "$jsonl.tmp" "$jsonl"
  fi
done

exit 0
