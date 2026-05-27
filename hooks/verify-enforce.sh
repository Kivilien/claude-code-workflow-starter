#!/usr/bin/env bash
set -euo pipefail

LOG_DIR="$HOME/.claude/hook-logs"
LOG_FILE="$LOG_DIR/verify-enforce.log"

mkdir -p "$LOG_DIR"

INPUT=$(cat)
TRANSCRIPT=$(echo "$INPUT" | python3 -c "import sys,json; print(json.load(sys.stdin).get('transcript_path',''))" 2>/dev/null || echo "")

if [ -z "$TRANSCRIPT" ] || [ ! -f "$TRANSCRIPT" ]; then
  exit 0
fi

RESULT=$(python3 << 'PYEOF'
import json, sys, os, re

transcript = os.environ.get('TRANSCRIPT_PATH', '')
if not transcript:
    sys.exit(0)

# Read last 40 tool calls from transcript JSONL
tool_calls = []
try:
    with open(transcript) as f:
        lines = f.readlines()
    for line in lines[-80:]:
        line = line.strip()
        if not line:
            continue
        try:
            entry = json.loads(line)
            if entry.get('type') == 'tool_use':
                tool_calls.append({
                    'tool': entry.get('tool', ''),
                    'input': entry.get('input', {}),
                    'ok': True  # simplified
                })
            elif entry.get('type') == 'tool_result':
                pass  # we just need tool_use events
        except:
            pass
except Exception as e:
    print(json.dumps({'block': False, 'reason': f'Error reading transcript: {e}'}))
    sys.exit(0)

# Find last Edit/Write/MultiEdit
code_extensions = {'.ts', '.tsx', '.js', '.jsx', '.py', '.rs', '.go', '.java', '.rb', '.swift',
                   '.c', '.cpp', '.h', '.hpp', '.css', '.scss', '.less', '.vue', '.svelte',
                   '.json', '.yaml', '.yml', '.toml', '.sql', '.sh', '.bash', '.zsh',
                   '.html', '.htm', '.xml', '.kt', '.kts', '.dart', '.ex', '.exs', '.erl',
                   '.hrl', '.clj', '.cljs', '.edn', '.r', '.R', '.m', '.mm'}

last_edit_idx = -1
last_edit_file = ""
for i, tc in enumerate(tool_calls):
    if tc['tool'] in ('Edit', 'Write', 'MultiEdit'):
        fp = tc['input'].get('file_path', '')
        ext = os.path.splitext(fp)[1].lower() if fp else ''
        # Skip non-code files (docs, config, etc.)
        if ext in ('.md', '.txt', '.rst', '.adoc', '.csv'):
            if not any(kw in fp.lower() for kw in ['claude.md', 'makefile', 'dockerfile', '.env']):
                continue
        last_edit_idx = i
        last_edit_file = fp

# No code edits found — allow stop
if last_edit_idx == -1:
    print(json.dumps({'block': False, 'reason': 'no code edits detected'}))
    sys.exit(0)

# Look for verification commands AFTER the last edit
verification_patterns = [
    r'npm\s+(test|run\s+test)', r'npx\s+(jest|vitest|mocha|ava|playwright)',
    r'pytest', r'python3?\s+-m\s+pytest', r'python3?\s+-m\s+unittest',
    r'cargo\s+(test|check|clippy)', r'go\s+(test|vet|build)',
    r'mix\s+test', r'bundle\s+exec\s+(rspec|rake)',
    r'make\s+test', r'tsc\b', r'eslint', r'prettier',
    r'ruff\s+check', r'mypy', r'black\s+--check',
    r'npm\s+run\s+build', r'npx\s+next\s+build',
    r'.\/gradlew\s+(test|check)', r'mvn\s+(test|verify)',
    r'dotnet\s+test', r'phpunit', r'vendor/bin/phpunit',
    r'swift\s+test', r'xcodebuild\s+test',
]

found_verification = False
for tc in tool_calls[last_edit_idx + 1:]:
    cmd = tc['input'].get('command', '')
    for pat in verification_patterns:
        if re.search(pat, cmd, re.IGNORECASE):
            found_verification = True
            break
    if found_verification:
        break

if found_verification:
    print(json.dumps({'block': False, 'reason': 'verification found after edits'}))
else:
    print(json.dumps({
        'block': True,
        'reason': f'检测到代码编辑 ({last_edit_file}) 但未运行验证。请运行测试/lint/build 确认改动正确。'
    }))

PYEOF
)

BLOCK=$(echo "$RESULT" | python3 -c "import sys,json; print('true' if json.load(sys.stdin).get('block') else 'false')" 2>/dev/null || echo "false")
REASON=$(echo "$RESULT" | python3 -c "import sys,json; print(json.load(sys.stdin).get('reason',''))" 2>/dev/null || echo "")

echo "[$(date '+%Y-%m-%d %H:%M:%S')] block=$BLOCK reason=$REASON" >> "$LOG_FILE"

if [ "$BLOCK" = "true" ]; then
  echo "$REASON" >&2
  exit 2
fi

exit 0
