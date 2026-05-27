#!/usr/bin/env bash
set -euo pipefail

LOG_DIR="$HOME/.claude/hook-logs"
ACTIVITY_FILE="$LOG_DIR/activity.jsonl"
LEARNINGS_FILE="$LOG_DIR/learnings.md"
ANALYZER="$HOME/.claude/hooks/pattern-analyzer.py"

mkdir -p "$LOG_DIR"

INPUT=$(cat)
EVENT=$(echo "$INPUT" | python3 -c "import sys,json; print(json.load(sys.stdin).get('hook_event_name',''))" 2>/dev/null || echo "")

if [ "$EVENT" = "PostToolUse" ]; then
    # Log structured activity — keep it fast
    echo "$INPUT" | python3 -c "
import sys, json, time
try:
    d = json.load(sys.stdin)
    entry = {
        'ts': time.time(),
        'tool': d.get('tool_name',''),
        'file': d.get('tool_input',{}).get('file_path',''),
        'cwd': d.get('cwd',''),
        'session': d.get('session_id','')[:8]
    }
    # Estimate change type based on tool response
    resp = d.get('tool_response',{})
    entry['ok'] = resp.get('exitCode',0) == 0 if 'exitCode' in resp else True
    print(json.dumps(entry))
except: pass
" >> "$ACTIVITY_FILE" 2>/dev/null || true

elif [ "$EVENT" = "Stop" ]; then
    # Run pattern analysis at session end
    if [ -f "$ANALYZER" ] && [ -f "$ACTIVITY_FILE" ]; then
        python3 "$ANALYZER" >> "$LOG_DIR/learning-capture.log" 2>&1 || true
    fi
fi

exit 0
