#!/usr/bin/env bash
set -euo pipefail

INPUT=$(cat)
COMMAND=$(echo "$INPUT" | python3 -c "import sys,json; print(json.load(sys.stdin).get('tool_input',{}).get('command',''))" 2>/dev/null || echo "")

# Category 1: Destructive filesystem operations
if echo "$COMMAND" | grep -qE "(^|[|;&])\s*rm\s+-rf\s+/"; then
  echo "BLOCKED: rm -rf / 是破坏性操作。如确需删除，请小范围逐文件操作。" >&2
  exit 2
fi

# Category 2: Force push to main/master
if echo "$COMMAND" | grep -qE "git\s+push\s+.*(--force|-f).*(main|master)"; then
  echo "BLOCKED: 禁止 force push 到 main/master 分支。" >&2
  exit 2
fi

# Category 3: Database destruction
if echo "$COMMAND" | grep -qE "DROP\s+(TABLE|DATABASE|SCHEMA)"; then
  echo "BLOCKED: DROP TABLE/DATABASE 操作被拦截。如需执行，请先在终端手动确认。" >&2
  exit 2
fi

# Category 4: Curl piped to bash
if echo "$COMMAND" | grep -qE "curl.*\|.*(ba)?sh"; then
  echo "BLOCKED: curl | bash 存在远程代码执行风险。请先下载检查后再执行。" >&2
  exit 2
fi

# Category 5: chmod 777
if echo "$COMMAND" | grep -qE "chmod\s+(-R\s+)?777"; then
  echo "BLOCKED: chmod 777 权限过于开放。请使用更精细的权限设置。" >&2
  exit 2
fi

exit 0
