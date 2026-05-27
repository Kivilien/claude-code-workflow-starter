#!/usr/bin/env bash
set -euo pipefail

# ============================================================
# Claude Code Workflow Starter — 一键安装脚本
# ============================================================

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
CLAUDE_DIR="$HOME/.claude"
HOOKS_DIR="$CLAUDE_DIR/hooks"
LOGS_DIR="$CLAUDE_DIR/hook-logs"
MEMORY_DIR="$CLAUDE_DIR/memory"
PROJECTS_DIR="$CLAUDE_DIR/projects/-/memory"

BOLD="\033[1m"
DIM="\033[2m"
GREEN="\033[32m"
YELLOW="\033[33m"
CYAN="\033[36m"
CYAN="\033[36m"
RESET="\033[0m"

echo ""
echo -e "${BOLD}${CYAN}╔══════════════════════════════════════════╗${RESET}"
echo -e "${BOLD}${CYAN}║   Claude Code Workflow Starter v1.0     ║${RESET}"
echo -e "${BOLD}${CYAN}╚══════════════════════════════════════════╝${RESET}"
echo ""
echo "此脚本将安装完整的 Claude Code 基础工作流："
echo "  • 8 个 Hook 脚本（安全拦截、质量检查、会话交接...）"
echo "  • 全局 CLAUDE.md 模板"
echo "  • 记忆系统（MEMORY.md）"
echo "  • 可选：Obsidian Vault 集成"
echo ""

# ---- 1. 检查前提 ----
echo -e "${BOLD}[1/6]${RESET} 检查环境..."

MISSING=""
command -v python3 >/dev/null 2>&1 || MISSING="$MISSING python3"
command -v bash >/dev/null 2>&1 || MISSING="$MISSING bash"

if [ -n "$MISSING" ]; then
  echo -e "${YELLOW}缺少依赖:${RESET}$MISSING"
  echo "请先安装后再运行此脚本。"
  exit 1
fi
echo "  ✅ python3 + bash"

# ---- 2. 创建目录结构 ----
echo -e "${BOLD}[2/6]${RESET} 创建目录结构..."

mkdir -p "$HOOKS_DIR"
mkdir -p "$LOGS_DIR"
mkdir -p "$MEMORY_DIR"
mkdir -p "$PROJECTS_DIR"

echo "  ✅ ~/.claude/hooks/"
echo "  ✅ ~/.claude/hook-logs/"
echo "  ✅ ~/.claude/memory/"

# ---- 3. 安装 Hook 脚本 ----
echo -e "${BOLD}[3/6]${RESET} 安装 Hook 脚本..."

COPIED=0
for script in "$SCRIPT_DIR/hooks/"*.sh "$SCRIPT_DIR/hooks/"*.py; do
  [ -f "$script" ] || continue
  name=$(basename "$script")
  cp "$script" "$HOOKS_DIR/$name"
  chmod +x "$HOOKS_DIR/$name" 2>/dev/null || true
  echo "  ✅ $name"
  COPIED=$((COPIED + 1))
done

echo "  已安装 $COPIED 个脚本"

# ---- 4. 配置 settings.json ----
echo -e "${BOLD}[4/6]${RESET} 配置 settings.json..."

SETTINGS="$CLAUDE_DIR/settings.json"

# 生成 hooks 配置 JSON
HOST_HOOKS_DIR="$HOOKS_DIR"
HOOKS_CONFIG=$(cat <<HOOKSJSON
{
  "SessionStart": [
    {"command": "$HOST_HOOKS_DIR/session-start.sh"}
  ],
  "PreToolUse": [
    {"matcher": "Bash", "command": "$HOST_HOOKS_DIR/safety-guard.sh"}
  ],
  "PostToolUse": [
    {"matcher": "Edit|Write", "command": "$HOST_HOOKS_DIR/auto-quality-check.sh"},
    {"matcher": "*", "command": "$HOST_HOOKS_DIR/learning-capture.sh"}
  ],
  "PreCompact": [
    {"command": "$HOST_HOOKS_DIR/precompact-enhanced.sh"}
  ],
  "Stop": [
    {"command": "$HOST_HOOKS_DIR/verify-enforce.sh"},
    {"command": "$HOST_HOOKS_DIR/learning-capture.sh"},
    {"command": "$HOST_HOOKS_DIR/session-handoff.sh"}
  ]
}
HOOKSJSON
)

export SETTINGS="$SETTINGS"
export HOOKS_CONFIG="$HOOKS_CONFIG"

python3 << PYEOF
import json, os

settings_path = os.path.expanduser(os.environ.get('SETTINGS', ''))
hooks_config = json.loads(os.environ.get('HOOKS_CONFIG', '{}'))

# Load existing or create new
if os.path.exists(settings_path):
    with open(settings_path) as f:
        try:
            settings = json.load(f)
        except:
            print("⚠️  现有 settings.json 解析失败，将创建备份后重新生成")
            os.rename(settings_path, settings_path + '.backup')
            settings = {}
else:
    settings = {}

# Merge hooks — preserve existing hooks if user already configured some
existing_hooks = settings.get('hooks', {})
for event, handlers in hooks_config.items():
    if event in existing_hooks:
        existing_cmds = {h.get('command', '') for h in existing_hooks[event]}
        for h in handlers:
            if h.get('command', '') not in existing_cmds:
                existing_hooks[event].append(h)
    else:
        existing_hooks[event] = handlers

settings['hooks'] = existing_hooks

# Ensure other required keys exist
settings.setdefault('hasCompletedOnboarding', True)

with open(settings_path, 'w') as f:
    json.dump(settings, f, indent=2, ensure_ascii=False)

print("  ✅ settings.json 已配置")
print(f"     {len(existing_hooks)} 个 hook 事件, {sum(len(v) for v in existing_hooks.values())} 个处理器")
PYEOF

# ---- 5. 安装模板 ----
echo -e "${BOLD}[5/6]${RESET} 安装模板文件..."

# CLAUDE.md
if [ -f "$CLAUDE_DIR/CLAUDE.md" ]; then
  echo "  ⏭️  CLAUDE.md 已存在，跳过（保留你的版本）"
else
  cp "$SCRIPT_DIR/templates/CLAUDE.md" "$CLAUDE_DIR/CLAUDE.md"
  echo "  ✅ CLAUDE.md"
fi

# MEMORY.md
if [ -f "$PROJECTS_DIR/MEMORY.md" ]; then
  echo "  ⏭️  MEMORY.md 已存在，跳过"
else
  cp "$SCRIPT_DIR/memory/MEMORY.md" "$PROJECTS_DIR/MEMORY.md"
  echo "  ✅ MEMORY.md"
fi

# workflow.conf
if [ -f "$CLAUDE_DIR/workflow.conf" ]; then
  echo "  ⏭️  workflow.conf 已存在，跳过"
else
  cp "$SCRIPT_DIR/config/workflow.conf" "$CLAUDE_DIR/workflow.conf"
  echo "  ✅ workflow.conf（可在 ~/.claude/workflow.conf 修改 Vault 路径）"
fi

# ---- 6. Vault 集成（可选） ----
echo -e "${BOLD}[6/6]${RESET} Vault 集成..."

# Source workflow.conf for VAULT_DIR
WORKFLOW_CONF="$CLAUDE_DIR/workflow.conf"
if [ -f "$WORKFLOW_CONF" ]; then
  source "$WORKFLOW_CONF"
fi

if [ -n "${VAULT_DIR:-}" ] && [ -d "$VAULT_DIR" ]; then
  echo "  ✅ 检测到 Vault: $VAULT_DIR"

  # Create vault .claude dir
  VAULT_CLAUDE="$VAULT_DIR/.claude"
  mkdir -p "$VAULT_CLAUDE"

  # knowledge-map.md
  if [ -f "$VAULT_CLAUDE/knowledge-map.md" ]; then
    echo "  ⏭️  knowledge-map.md 已存在，跳过"
  else
    cp "$SCRIPT_DIR/templates/knowledge-map.md" "$VAULT_CLAUDE/knowledge-map.md"
    echo "  ✅ knowledge-map.md"
  fi

  # last-ingest marker
  if [ ! -f "$VAULT_CLAUDE/last-ingest" ]; then
    touch "$VAULT_CLAUDE/last-ingest"
    echo "  ✅ last-ingest 标记"
  fi

  # daily directory
  mkdir -p "$VAULT_DIR/daily"
  echo "  ✅ daily/ 目录"
else
  echo "  ⏭️  未检测到 Vault（如需使用，编辑 ~/.claude/workflow.conf 设置 VAULT_DIR）"
fi

# ---- 完成 ----
echo ""
echo -e "${BOLD}${GREEN}╔══════════════════════════════════════════╗${RESET}"
echo -e "${BOLD}${GREEN}║        安装完成！                        ║${RESET}"
echo -e "${BOLD}${GREEN}╚══════════════════════════════════════════╝${RESET}"
echo ""
echo "已安装的组件："
echo "  📁 ~/.claude/hooks/        — $COPIED 个 hook 脚本"
echo "  📁 ~/.claude/hook-logs/    — 运行日志"
echo "  📁 ~/.claude/memory/       — 记忆系统"
echo "  📄 ~/.claude/CLAUDE.md     — 全局配置"
echo "  📄 ~/.claude/workflow.conf — 工作流配置"
echo "  📄 ~/.claude/settings.json — Hook 注册"
if [ -n "${VAULT_DIR:-}" ] && [ -d "$VAULT_DIR" ]; then
  echo "  📁 $VAULT_DIR/.claude/    — Vault 集成"
fi
echo ""
echo "下一步："
echo "  1. 重启 Claude Code 即可生效"
echo "  2. 编辑 ~/.claude/workflow.conf 设置你的 Vault 路径"
echo "  3. 编辑 ~/.claude/CLAUDE.md 添加你的个人偏好"
echo "  4. 在 Vault 的 knowledge-map.md 中构建你的知识体系"
echo ""

# Offer interactive onboarding
if [ -x "$SCRIPT_DIR/welcome.sh" ]; then
  echo -e "${CYAN}是否现在运行交互式新手引导？${RESET} ${DIM}(推荐，5 分钟了解全部功能)${RESET}"
  read -p "  [Y/n] " RUN_WELCOME
  if [ "${RUN_WELCOME:-y}" != "n" ] && [ "${RUN_WELCOME:-y}" != "N" ]; then
    bash "$SCRIPT_DIR/welcome.sh"
  else
    echo -e "  ${DIM}随时可运行: bash $(dirname "$SCRIPT_DIR")/welcome.sh${RESET}"
  fi
fi
echo ""
