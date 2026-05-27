#!/usr/bin/env bash
set -euo pipefail

LOG_DIR="$HOME/.claude/hook-logs"
LOG_FILE="$LOG_DIR/quality-check.log"
HOOK_SELF="$HOME/.claude/hooks/auto-quality-check.sh"

mkdir -p "$LOG_DIR"

INPUT=$(cat)
TOOL_NAME=$(echo "$INPUT" | python3 -c "import sys,json; print(json.load(sys.stdin).get('tool_name',''))" 2>/dev/null || echo "")

case "$TOOL_NAME" in
  Edit|Write|MultiEdit) ;;
  *) exit 0 ;;
esac

FILE_PATHS=$(echo "$INPUT" | python3 -c "
import sys, json
try:
    d = json.load(sys.stdin)
    ti = d.get('tool_input', {})
    paths = []
    if 'file_path' in ti:
        paths.append(ti['file_path'])
    if 'edits' in ti and isinstance(ti['edits'], list):
        for e in ti['edits']:
            if 'file_path' in e:
                paths.append(e['file_path'])
    print('\n'.join(paths))
except Exception:
    pass
" 2>/dev/null || true)

if [ -z "$FILE_PATHS" ]; then
  exit 0
fi

CRITICAL_ISSUES=0
WARNINGS=""

while IFS= read -r FP; do
  [ -z "$FP" ] && continue
  [ "$FP" = "$HOOK_SELF" ] && continue
  [ ! -f "$FP" ] && continue

  ANALYSIS=$(python3 << PYEOF
import sys, json, re

fp = """$FP"""
try:
    with open(fp, 'r', errors='replace') as f:
        content = f.read()
except:
    print(json.dumps({'issues': [], 'critical': False, 'todo_count': 0}))
    sys.exit(0)

issues = []
critical = False
lines = content.split('\n')

# 1. Debug artifacts
debug_map = [
    ('console.log', r'console\.\s*log\s*\('),
    ('debugger', r'debugger\s*;?\s*$'),
]
for name, pat in debug_map:
    for i, line in enumerate(lines, 1):
        if re.search(pat, line):
            issues.append(f'DEBUG:{name}:{i}')

# 2. Security smells
sec_map = [
    ('password', r'(password|passwd|pwd)\s*=\s*["\x27]'),
    ('api_key', r'(api_key|apikey|api\.key)\s*=\s*["\x27]'),
    ('token', r'(token|access_token|secret_token)\s*=\s*["\x27]'),
    ('private_key', r'-----BEGIN\s+.*PRIVATE\s+KEY-----'),
]
for name, pat in sec_map:
    for i, line in enumerate(lines, 1):
        if re.search(pat, line, re.IGNORECASE):
            stripped = line.strip()
            if re.search(r'YOUR_|CHANGE_ME|placeholder|example', stripped, re.IGNORECASE):
                continue
            if stripped.startswith('#'):
                continue
            issues.append(f'SEC:{name}:{i}')
            critical = True
            break

# 3. TODO count
todo_count = 0
for i, line in enumerate(lines, 1):
    if re.search(r'\b(TODO|FIXME|HACK)\b', line):
        todo_count += 1
if todo_count > 5:
    issues.append(f'TODO_COUNT:{todo_count}')

print(json.dumps({'issues': issues, 'critical': critical, 'todo_count': todo_count}))
PYEOF
) || true

  if [ -n "$ANALYSIS" ]; then
    IS_CRITICAL=$(echo "$ANALYSIS" | python3 -c "import sys,json; print('true' if json.load(sys.stdin).get('critical') else 'false')" 2>/dev/null || echo "false")
    ISSUES=$(echo "$ANALYSIS" | python3 -c "import sys,json; [print(i) for i in json.load(sys.stdin).get('issues',[])]" 2>/dev/null || true)

    if [ -n "$ISSUES" ]; then
      while IFS= read -r ISSUE; do
        [ -z "$ISSUE" ] && continue
        case "$ISSUE" in
          SEC:*)
            CAT=$(echo "$ISSUE" | cut -d: -f2)
            LINE=$(echo "$ISSUE" | cut -d: -f3)
            WARNINGS="${WARNINGS}[SECURITY] ${FP}:${LINE} - hardcoded ${CAT}\n"
            CRITICAL_ISSUES=$((CRITICAL_ISSUES + 1))
            ;;
          DEBUG:*)
            CAT=$(echo "$ISSUE" | cut -d: -f2)
            LINE=$(echo "$ISSUE" | cut -d: -f3)
            WARNINGS="${WARNINGS}[DEBUG] ${FP}:${LINE} - ${CAT} found\n"
            ;;
          TODO_COUNT:*)
            CNT=$(echo "$ISSUE" | cut -d: -f2)
            WARNINGS="${WARNINGS}[TODO] ${FP} - ${CNT} TODO/FIXME/HACK markers (threshold: 5)\n"
            ;;
        esac
      done <<< "$ISSUES"
    fi
  fi
done <<< "$FILE_PATHS"

if [ -n "$WARNINGS" ]; then
  printf "[%s] %s\n%b" "$(date '+%Y-%m-%d %H:%M:%S')" "$TOOL_NAME" "$WARNINGS" >> "$LOG_FILE"
fi

if [ "$CRITICAL_ISSUES" -gt 0 ]; then
  echo -e "$WARNINGS" >&2
  exit 2
fi

exit 0
