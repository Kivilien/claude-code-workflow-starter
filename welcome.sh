#!/usr/bin/env bash
set -euo pipefail

CLAUDE_DIR="${HOME}/.claude"
BOLD="\033[1m"
DIM="\033[2m"
GREEN="\033[32m"
YELLOW="\033[33m"
CYAN="\033[36m"
MAGENTA="\033[35m"
RED="\033[31m"
RESET="\033[0m"
CHECK="✅"
ARROW="→"
BULLET="•"

press() { read -p ""; }
section() { echo ""; echo -e "${BOLD}${CYAN}━━━ $1 ━━━${RESET}"; echo ""; }

# ── 封面 ──
[ -z "${TERM:-}" ] && export TERM=xterm-256color
clear 2>/dev/null || true
echo ""
echo -e "${CYAN}${BOLD}   ╔══════════════════════════════════════════════╗${RESET}"
echo -e "${CYAN}${BOLD}   ║                                              ║${RESET}"
echo -e "${CYAN}${BOLD}   ║     Claude Code Workflow Starter             ║${RESET}"
echo -e "${CYAN}${BOLD}   ║     新手引导 · 5 分钟了解你的新工作流         ║${RESET}"
echo -e "${CYAN}${BOLD}   ║                                              ║${RESET}"
echo -e "${CYAN}${BOLD}   ╚══════════════════════════════════════════════╝${RESET}"
echo ""
echo -e "  按 ${BOLD}Enter${RESET} 开始 ${DIM}(全程约 5 分钟，随时 Ctrl+C 退出)${RESET}"
press

# ── 第 1 站：全局视图 ──
section "第 1 站 · 你装了什么"
echo "安装脚本在 Claude Code 上挂载了一套自动化系统："
echo ""
echo -e "   ${GREEN}启动时${RESET}"
echo -e "   ├─ 自动加载你的知识原则（knowledge-map.md）"
echo -e "   ├─ 恢复上次会话的工作上下文"
echo -e "   └─ 检测未处理的学习资料"
echo ""
echo -e "   ${YELLOW}运行时${RESET}"
echo -e "   ├─ 拦截危险命令（rm -rf /、force push main...）"
echo -e "   ├─ 编辑代码后扫描 debug 遗留、密钥泄露"
echo -e "   └─ 记录所有操作日志"
echo ""
echo -e "   ${MAGENTA}结束时${RESET}"
echo -e "   ├─ 检查代码是否跑过测试"
echo -e "   ├─ 分析工作模式，发现改进空间"
echo -e "   └─ 自动写会话交接，下次启动无缝续接"
echo ""
echo -e "${DIM}这些全部自动运行，不需要你手动触发任何东西。${RESET}"
press

# ── 第 2 站：Hooks 是怎么工作的 ──
section "第 2 站 · 它怎么在后台保护你"
echo "想象 Claude Code 是一个流水线，Hook 就是流水线上的检查站："
echo ""
echo -e "   ${CYAN}你说「帮我删掉那个文件夹」${RESET}"
echo -e "   ${ARROW} ${YELLOW}PreToolUse${RESET} 检查站：这个命令危险吗？"
echo -e "   ${ARROW} 安全 ${ARROW} 放行执行 | 危险 ${ARROW} ${RED}拦截并警告${RESET}"
echo ""
echo -e "   ${CYAN}你让 Claude 改了一段代码${RESET}"
echo -e "   ${ARROW} ${GREEN}PostToolUse${RESET} 检查站：有没有留下 console.log？"
echo -e "   ${ARROW} 有没有不小心硬编码了密钥？"
echo ""
echo -e "   ${CYAN}会话上下文快满了${RESET}"
echo -e "   ${ARROW} ${MAGENTA}PreCompact${RESET} 检查站：赶紧保存当前工作摘要！"
echo ""
echo -e "   ${CYAN}你要结束会话了${RESET}"
echo -e "   ${ARROW} ${RED}Stop${RESET} 检查站：代码测试跑了吗？写交接记录了吗？"
echo ""
echo -e "${DIM}5 个检查站 × 8 个检查员 = 你不再需要记住任何流程${RESET}"
press

# ── 第 3 站：你会看到的变化 ──
section "第 3 站 · 下次启动 Claude Code 你会看到什么"
echo "重启 Claude Code 后，会话开头会自动出现："
echo ""
echo -e "   ${CYAN}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${RESET}"
echo -e "   ${BOLD}知识原则${RESET} (来自 Vault Knowledge Map)"
echo -e "   ${DIM}| # | 原则                        | 来源${RESET}"
echo -e "   ${DIM}| 1 | 默认用最简单的方案           | ...${RESET}"
echo -e "   ${DIM}| 2 | 复杂度是成本                 | ...${RESET}"
echo -e "   ${CYAN}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${RESET}"
echo -e "   ${BOLD}会话恢复${RESET} — 上次工作上下文"
echo -e "   ${DIM}最近任务: 修复登录页样式 | 关键文件: Login.tsx${RESET}"
echo -e "   ${CYAN}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${RESET}"
echo ""
echo "这就是你的「数字外脑」——每次启动自动恢复上下文。"
press

# ── 第 4 站：三个核心文件 ──
section "第 4 站 · 你需要认识的三个文件"
echo ""
echo -e "   ${BOLD}1. ~/.claude/CLAUDE.md${RESET}"
echo -e "   ${DIM}你的全局偏好。告诉 Claude 你喜欢怎么协作。${RESET}"
echo -e "   比如：默认说中文、先分析再写代码、用 Skill 优先于裸指令"
echo ""
echo -e "   ${BOLD}2. ~/.claude/workflow.conf${RESET}"
echo -e "   ${DIM}工作流配置。目前只有一个配置项：Vault 路径。${RESET}"
echo -e "   如果你用 Obsidian，把路径写在这里就能启用知识库功能"
echo ""
echo -e "   ${BOLD}3. knowledge-map.md${RESET} (在你的 Vault/.claude/ 里)"
echo -e "   ${DIM}你的知识原则表。每次启动自动加载。${RESET}"
echo -e "   把你在工作中学到的原则写进去，它会变得越来越聪明"
echo ""

# 交互：配置 Vault
if [ -f "$CLAUDE_DIR/workflow.conf" ]; then
  source "$CLAUDE_DIR/workflow.conf" 2>/dev/null || true
fi
CURRENT_VAULT="${VAULT_DIR:-$HOME/Documents/Obsidian Vault}"

echo -e "   ${YELLOW}${BOLD}快速配置：你的 Obsidian Vault 在哪？${RESET}"
echo -e "   ${DIM}直接回车使用默认路径，或输入你的路径${RESET}"
echo ""
echo -e "   默认路径: ${CYAN}${CURRENT_VAULT}${RESET}"
if [ -d "$CURRENT_VAULT" ]; then
  echo -e "   ${GREEN}${CHECK} 检测到此目录存在${RESET}"
else
  echo -e "   ${YELLOW}⚠ 未检测到此目录（Vault 功能会跳过，不影响使用）${RESET}"
fi
echo ""
read -p "   输入新路径（回车跳过）: " USER_VAULT
echo ""

if [ -n "$USER_VAULT" ]; then
  # Update workflow.conf
  cat > "$CLAUDE_DIR/workflow.conf" << EOF
# Claude Code Workflow Configuration
VAULT_DIR="$USER_VAULT"
EOF
  echo -e "   ${GREEN}${CHECK} 已更新 Vault 路径: ${USER_VAULT}${RESET}"

  # Create vault integration files if vault exists
  if [ -d "$USER_VAULT" ]; then
    VAULT_CLAUDE="$USER_VAULT/.claude"
    mkdir -p "$VAULT_CLAUDE"

    if [ ! -f "$VAULT_CLAUDE/knowledge-map.md" ]; then
      # Find the starter template
      STARTER_DIR="$(cd "$(dirname "$0")" && pwd)"
      if [ -f "$STARTER_DIR/templates/knowledge-map.md" ]; then
        cp "$STARTER_DIR/templates/knowledge-map.md" "$VAULT_CLAUDE/knowledge-map.md"
      fi
    fi
    [ ! -f "$VAULT_CLAUDE/last-ingest" ] && touch "$VAULT_CLAUDE/last-ingest"
    mkdir -p "$USER_VAULT/daily"
    echo -e "   ${GREEN}${CHECK} Vault 集成已启用: knowledge-map + daily note${RESET}"
  fi
fi

press

# ── 第 5 站：记忆系统 ──
section "第 5 站 · 让 Claude 越来越懂你"
echo "工作流内置了一套「记忆系统」："
echo ""
echo -e "   ${BOLD}MEMORY.md${RESET}  ${DIM}(~/.claude/projects/-/memory/)${RESET}"
echo -e "   ${DIM}自动加载的工作知识索引，像大脑的海马体${RESET}"
echo ""
echo -e "   ${BOLD}memory/*.md${RESET}  ${DIM}(~/.claude/memory/)${RESET}"
echo -e "   ${DIM}详细的参考文档，按需加载，像大脑的长期记忆${RESET}"
echo ""
echo "使用方式："
echo -e "   ${BULLET} 每次学到重要原则，对 Claude 说 ${CYAN}「记住这个」${RESET}"
echo -e "   ${BULLET} Claude 会自动运行 extract-learnings 存到记忆里"
echo -e "   ${BULLET} 以后每次会话，相关的记忆会自动加载"
echo ""
echo -e "${DIM}不需要手动编辑文件——告诉 Claude 它就会自己存。${RESET}"
press

# ── 第 6 站：验证一切正常 ──
section "第 6 站 · 验证安装"

CHECKS_PASS=0
CHECKS_TOTAL=7

echo "正在检查你的安装..."
echo ""

# Check 1: Hook scripts
echo -ne "   Hook 脚本... "
HOOK_COUNT=$(ls "$CLAUDE_DIR/hooks/"*.sh 2>/dev/null | wc -l | tr -d ' ')
if [ "$HOOK_COUNT" -ge 8 ]; then
  echo -e "${GREEN}${CHECK} ${HOOK_COUNT} 个${RESET}"
  CHECKS_PASS=$((CHECKS_PASS + 1))
else
  echo -e "${RED}✗ 只有 ${HOOK_COUNT} 个（预期 8）${RESET}"
fi

# Check 2: settings.json
echo -ne "   settings.json... "
if python3 -c "import json; s=json.load(open('$CLAUDE_DIR/settings.json')); hooks=s.get('hooks',{}); assert len(hooks)>=4" 2>/dev/null; then
  echo -e "${GREEN}${CHECK} Hook 已注册${RESET}"
  CHECKS_PASS=$((CHECKS_PASS + 1))
else
  echo -e "${RED}✗ Hook 未正确注册${RESET}"
fi

# Check 3: CLAUDE.md
echo -ne "   CLAUDE.md... "
if [ -f "$CLAUDE_DIR/CLAUDE.md" ]; then
  echo -e "${GREEN}${CHECK} 存在${RESET}"
  CHECKS_PASS=$((CHECKS_PASS + 1))
else
  echo -e "${YELLOW}⚠ 未安装（运行 install.sh）${RESET}"
fi

# Check 4: workflow.conf
echo -ne "   workflow.conf... "
if [ -f "$CLAUDE_DIR/workflow.conf" ]; then
  echo -e "${GREEN}${CHECK} 存在${RESET}"
  CHECKS_PASS=$((CHECKS_PASS + 1))
else
  echo -e "${YELLOW}⚠ 未安装${RESET}"
fi

# Check 5: memory
echo -ne "   记忆系统... "
if [ -f "$CLAUDE_DIR/projects/-/memory/MEMORY.md" ]; then
  echo -e "${GREEN}${CHECK} MEMORY.md 就绪${RESET}"
  CHECKS_PASS=$((CHECKS_PASS + 1))
else
  echo -e "${YELLOW}⚠ 未安装${RESET}"
fi

# Check 6: Vault integration
echo -ne "   Vault 集成... "
if [ -f "$CLAUDE_DIR/workflow.conf" ]; then
  source "$CLAUDE_DIR/workflow.conf" 2>/dev/null || true
  if [ -n "${VAULT_DIR:-}" ] && [ -d "$VAULT_DIR/.claude/knowledge-map.md" ] 2>/dev/null; then
    echo -e "${GREEN}${CHECK} Vault 已连接${RESET}"
  elif [ -n "${VAULT_DIR:-}" ] && [ -d "$VAULT_DIR" ]; then
    echo -e "${YELLOW}⚠ Vault 存在但 knowledge-map.md 缺失${RESET}"
  else
    echo -e "${DIM}— 未启用（可选功能）${RESET}"
  fi
else
  echo -e "${DIM}— 未配置${RESET}"
fi
CHECKS_PASS=$((CHECKS_PASS + 1))

# Check 7: Python
echo -ne "   Python3... "
if command -v python3 >/dev/null 2>&1; then
  echo -e "${GREEN}${CHECK} $(python3 --version 2>&1)${RESET}"
  CHECKS_PASS=$((CHECKS_PASS + 1))
else
  echo -e "${RED}✗ 未安装${RESET}"
fi

echo ""
echo -e "   ${BOLD}结果: ${CHECKS_PASS}/${CHECKS_TOTAL} 项通过${RESET}"
press

# ── 最后一站：接下来做什么 ──
section "终点站 · 接下来做什么"
echo ""
echo -e "   ${BOLD}1. 现在就重启 Claude Code${RESET}"
echo -e "   ${DIM}看看启动时自动加载的知识原则和上下文恢复${RESET}"
echo ""
echo -e "   ${BOLD}2. 打开 ~/.claude/CLAUDE.md${RESET}"
echo -e "   ${DIM}花 2 分钟改成你自己的偏好——这是你的「操作手册」${RESET}"
echo ""
echo -e "   ${BOLD}3. 在你的 Vault knowledge-map.md 里加一条原则${RESET}"
echo -e "   ${DIM}任何你觉得「这个很重要」的工作原则，下次启动就会自动加载${RESET}"
echo ""
echo -e "   ${BOLD}4. 完成一个真实任务${RESET}"
echo -e "   ${DIM}体会一下：安全拦截、上下文恢复、会话交接都是自动的${RESET}"
echo ""
echo -e "   ${BOLD}5. 遇到问题？${RESET}"
echo -e "   ${DIM}运行 ${CYAN}bash ~ （install.sh 所在目录）/welcome.sh${RESET}${DIM} 重新走一遍引导${RESET}"
echo -e "   ${DIM}运行 ${CYAN}cat ~/.claude/hook-logs/context.log${RESET}${DIM} 查看后台日志${RESET}"
echo ""

echo -e "${GREEN}${BOLD}   ╔══════════════════════════════════════════════╗${RESET}"
echo -e "${GREEN}${BOLD}   ║     准备好让你的 Claude Code 升级了。        ║${RESET}"
echo -e "${GREEN}${BOLD}   ║     享受更聪明、更安全的协作体验。           ║${RESET}"
echo -e "${GREEN}${BOLD}   ╚══════════════════════════════════════════════╝${RESET}"
echo ""
