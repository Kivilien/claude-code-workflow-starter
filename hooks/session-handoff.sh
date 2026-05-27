#!/usr/bin/env bash
set -euo pipefail

INPUT=$(cat)
TRANSCRIPT=$(echo "$INPUT" | python3 -c "import sys,json; print(json.load(sys.stdin).get('transcript_path',''))" 2>/dev/null || echo "")
CWD=$(echo "$INPUT" | python3 -c "import sys,json; print(json.load(sys.stdin).get('cwd',''))" 2>/dev/null || pwd)
SESSION_ID=$(echo "$INPUT" | python3 -c "import sys,json; print(json.load(sys.stdin).get('session_id','unknown'))" 2>/dev/null || echo "unknown")

# Find project root
PROJECT_ROOT=""
if [ -f "$CWD/STATUS.md" ] || [ -d "$CWD/.git" ] || [ -f "$CWD/.git" ]; then
  PROJECT_ROOT="$CWD"
elif [ -f "$CWD/../STATUS.md" ] || [ -d "$CWD/../.git" ]; then
  PROJECT_ROOT="$(dirname "$CWD")"
else
  PROJECT_ROOT="$CWD"
fi

STATUS_FILE="$PROJECT_ROOT/STATUS.md"

# Extract context from transcript
SUMMARY=""
if [ -n "$TRANSCRIPT" ] && [ -f "$TRANSCRIPT" ]; then
  export TRANSCRIPT_PATH="$TRANSCRIPT"
  export HOME_DIR="$HOME"
  SUMMARY=$(python3 << PYEOF
import json, os

transcript = os.environ.get('TRANSCRIPT_PATH', '')
home_dir = os.environ.get('HOME_DIR', os.path.expanduser('~'))
if not transcript:
    print('')
    exit(0)

try:
    with open(transcript) as f:
        lines = f.readlines()

    files_changed = set()
    completed_tasks = []
    in_progress_tasks = []
    last_user_msg = ""
    last_assistant_msg = ""

    for line in lines[-300:]:
        line = line.strip()
        if not line:
            continue
        try:
            entry = json.loads(line)
            t = entry.get('type', '')
            if t == 'tool_use':
                tool = entry.get('tool', '')
                inp = entry.get('input', {})
                fp = inp.get('file_path', '')
                if fp:
                    files_changed.add(fp)
                if tool == 'TodoWrite':
                    todos = inp.get('todos', [])
                    for td in todos:
                        status = td.get('status', '')
                        content = td.get('content', '')
                        if status == 'completed':
                            completed_tasks.append(content)
                        elif status == 'in_progress':
                            in_progress_tasks.append(content)
            elif t == 'user_message':
                last_user_msg = entry.get('message', '')[:200]
            elif t == 'assistant_message':
                last_assistant_msg = entry.get('message', '')[:200]
        except:
            pass

    parts = []
    if completed_tasks:
        parts.append(f"本次完成: {', '.join(completed_tasks[-5:])}")
    if in_progress_tasks:
        parts.append(f"进行中: {', '.join(in_progress_tasks[:3])}")
    if files_changed:
        recent = [f for f in list(files_changed)[-8:] if not f.startswith(home_dir + '/.claude/')]
        if recent:
            parts.append(f"关键文件: {', '.join(recent)}")

    print(' | '.join(parts))
except Exception as e:
    print(f'(分析异常: {e})')
PYEOF
)

fi

NOW=$(date '+%Y-%m-%d %H:%M')
SHORT_ID="${SESSION_ID:0:12}"

{
  echo ""
  echo "### 会话交接 — $NOW"
  echo "- 会话: $SHORT_ID"
  echo "- 工作目录: $PROJECT_ROOT"
  if [ -n "$SUMMARY" ]; then
    echo "- 摘要: $SUMMARY"
  fi
  echo "- 上下文状态: 正常"
  echo ""
} >> "$STATUS_FILE"

exit 0
