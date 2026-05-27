#!/usr/bin/env bash
set -euo pipefail

LOG_DIR="$HOME/.claude/hook-logs"
HANDOFF="$HOME/.claude/session-handoff.md"
mkdir -p "$LOG_DIR"

INPUT=$(cat)
SESSION_ID=$(echo "$INPUT" | python3 -c "import sys,json; print(json.load(sys.stdin).get('session_id','unknown'))" 2>/dev/null || echo "unknown")
TRANSCRIPT=$(echo "$INPUT" | python3 -c "import sys,json; print(json.load(sys.stdin).get('transcript_path',''))" 2>/dev/null || echo "")
CWD=$(echo "$INPUT" | python3 -c "import sys,json; print(json.load(sys.stdin).get('cwd',''))" 2>/dev/null || pwd)
TRIGGER=$(echo "$INPUT" | python3 -c "import sys,json; print(json.load(sys.stdin).get('trigger','auto'))" 2>/dev/null || echo "auto")

# Analyze transcript for key context
SUMMARY=""
if [ -n "$TRANSCRIPT" ] && [ -f "$TRANSCRIPT" ]; then
  SUMMARY=$(python3 << PYEOF
import json, re, os

transcript = "$TRANSCRIPT"
try:
    with open(transcript) as f:
        lines = f.readlines()

    files_changed = set()
    tools_used = set()
    last_user_msg = ""
    task_indicators = []

    for line in lines[-200:]:
        line = line.strip()
        if not line:
            continue
        try:
            entry = json.loads(line)
            t = entry.get('type','')
            if t == 'tool_use':
                tools_used.add(entry.get('tool',''))
                inp = entry.get('input',{})
                fp = inp.get('file_path','')
                if fp:
                    files_changed.add(fp)
                if entry.get('tool') == 'TodoWrite':
                    todos = inp.get('todos',[])
                    for td in todos:
                        if td.get('status') == 'in_progress':
                            task_indicators.append(td.get('content',''))
            elif t == 'user_message':
                last_user_msg = entry.get('message','')[:200]
        except:
            pass

    parts = []
    if last_user_msg:
        parts.append(f"最近任务: {last_user_msg[:150]}")
    if task_indicators:
        parts.append(f"进行中: {', '.join(task_indicators[:3])}")
    if files_changed:
        recent_files = list(files_changed)[-8:]
        parts.append(f"最近文件: {', '.join(recent_files)}")
    if tools_used:
        parts.append(f"使用工具: {', '.join(sorted(tools_used)[:8])}")

    print(' | '.join(parts))
except Exception as e:
    print(f"(转录分析错误: {e})")
PYEOF
)
fi

# Write handoff entry
{
  echo ""
  echo "### 上下文压缩 — $(date '+%Y-%m-%d %H:%M') (${TRIGGER})"
  echo "- 会话: ${SESSION_ID:0:12}"
  echo "- 工作目录: $CWD"
  echo "- 摘要: ${SUMMARY:-无可用摘要}"
  echo ""
} >> "$HANDOFF"

# Build additional context for compactor
ADDITIONAL="会话交接已保存到 session-handoff.md。"
if [ -n "$SUMMARY" ]; then
  ADDITIONAL="$ADDITIONAL 关键上下文: $SUMMARY"
fi

# Output JSON for the compactor
python3 << PYEOF
import json
print(json.dumps({
    "continue": True,
    "hookSpecificOutput": {
        "hookEventName": "PreCompact",
        "additionalContext": """$ADDITIONAL"""
    }
}))
PYEOF

echo "[$(date '+%Y-%m-%d %H:%M:%S')] PreCompact saved handoff (trigger=$TRIGGER, session=${SESSION_ID:0:12})" >> "$LOG_DIR/context.log"
exit 0
