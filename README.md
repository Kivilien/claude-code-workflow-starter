# Claude Code Workflow Starter

> 给 Claude Code 装上自动驾驶系统——5 分钟，让你的 AI 编程助手更安全、更聪明、更懂你。

## 这是什么？

如果你在用 Claude Code 写代码、管知识库、做内容，你可能会遇到这些问题：

- "上次写到哪了？" — 每次开新会话像失忆
- "我忘了跑测试" — 改完代码直接提交，CI 红了
- "差点 rm -rf /" — Claude 不会拦你，但 Hook 会
- "这个原则上次说过" — 每次都重新解释偏好

这个项目用 **8 个 Hook 脚本** 解决了以上所有问题。装完即用，零配置上手。

## 5 分钟快速开始

```bash
# 1. 克隆
git clone https://github.com/YOUR_USER/claude-code-workflow-starter.git
cd claude-code-workflow-starter

# 2. 安装
bash install.sh

# 3. 跟着引导走一遍（安装完自动弹出，也可以随时手动运行）
bash welcome.sh

# 4. 重启 Claude Code，看到启动信息就说明成功了
```

## 装完之后发生了什么？

这是你下次打开 Claude Code 时会看到的变化：

```
启动会话
  │
  ├─ 📋 自动加载你的知识原则 ("默认用最简单的方案"、"先分析再写代码"...)
  ├─ 🔄 恢复上次工作上下文 ("上次在改 Login.tsx，卡在表单验证...")
  └─ 📝 自动创建今日笔记 (如果连了 Obsidian Vault)

编写代码
  │
  ├─ 🛡️  rm -rf /          → 被拦截
  ├─ 🛡️  force push main  → 被拦截
  ├─ 🛡️  curl | bash       → 被拦截
  │
  ├─ 🔍 编辑后自动扫描: console.log? 硬编码密钥? TODO 太多?
  └─ 📊 所有操作自动记录

会话结束
  │
  ├─ ✅ 代码跑过测试了吗? → 没跑就提醒
  ├─ 📈 模式分析 → 发现可以改进的工作习惯
  └─ 📝 自动写交接记录 → 下次启动无缝续接
```

**你不需要记住任何流程。它自动运行。**

## 组件说明

### Hook 脚本 (8个)

| 何时触发 | 脚本 | 做什么 | 对你意味着 |
|---------|------|--------|-----------|
| 启动会话 | `session-start.sh` | 加载知识地图 + 上下文恢复 + 健康检查 | 不用再说"上次写到哪了" |
| Bash 执行前 | `safety-guard.sh` | 拦截 rm -rf /、force push main 等 5 类危险操作 | 不会手滑删库 |
| 编辑代码后 | `auto-quality-check.sh` | 扫描 console.log、硬编码密钥、TODO 堆积 | 不会提交 debug 代码 |
| 每次工具调用 | `learning-capture.sh` | 记录操作日志 | 数据积累，用于模式分析 |
| 上下文压缩前 | `precompact-enhanced.sh` | 分析当前进度，保存交接记录 | 压缩后不会丢失上下文 |
| 会话结束 | `verify-enforce.sh` | 检查代码修改后是否跑了测试 | 不会再忘记跑测试 |
| 会话结束 | `learning-capture.sh` | 分析工作模式 | 自动发现可改进的习惯 |
| 会话结束 | `session-handoff.sh` | 在项目 STATUS.md 写交接记录 | 下次打开就知道做到哪了 |

### 模板文件

| 文件 | 位置 | 用途 |
|------|------|------|
| CLAUDE.md | `~/.claude/CLAUDE.md` | 你的全局偏好——告诉 Claude 你喜欢怎么协作 |
| knowledge-map.md | Vault 的 `.claude/` 目录 | 你的知识原则表——每次启动自动加载 |
| MEMORY.md | `~/.claude/projects/-/memory/` | 跨会话记忆索引——让 Claude 越来越懂你 |

## 适合谁用

- **Claude Code 新手** — 开箱即用，不用学 Hook 系统，装完就有安全网 + 上下文恢复
- **重度用户** — 在此基础上改 CLAUDE.md 和 knowledge-map.md，构建自己的知识体系
- **内容创作者** — Vault 集成 + daily note + 记忆系统，适合管理知识库

## 常见问题

**Q: 会影响 Claude Code 性能吗？**
A: 不会。Hook 脚本都是轻量级 bash/python，执行时间 < 100ms，你感觉不到。

**Q: 我已经有自己的 CLAUDE.md，会被覆盖吗？**
A: 不会。install.sh 检测到已有文件会跳过。只合并 hooks 配置到 settings.json。

**Q: 我不用 Obsidian，Vault 功能怎么办？**
A: 自动跳过。Vault 相关功能全是可选的，不用不影响任何其他功能。

**Q: 怎么验证安装成功了？**
A: 运行 `bash welcome.sh`，最后有自动验证环节。或者重启 Claude Code，看启动信息里有没有"知识原则"。

**Q: 能卸载吗？**
A: 能。README 底部有卸载命令。

**Q: 我能改 Hook 脚本吗？**
A: 当然。脚本全在 `~/.claude/hooks/`，改完重启 Claude Code 即可。建议改之前备份。

## 升级

```bash
cd claude-code-workflow-starter
git pull
bash install.sh  # 只会追加新 hooks，不会覆盖你的修改
```

## 卸载

```bash
# 从 settings.json 移除 hooks 配置（脚本文件保留在磁盘）
python3 -c "
import json, os
p = os.path.expanduser('~/.claude/settings.json')
s = json.load(open(p))
s.pop('hooks', None)
json.dump(s, open(p, 'w'), indent=2, ensure_ascii=False)
"

# 完全清理
rm -rf ~/.claude/hooks ~/.claude/hook-logs ~/.claude/memory
```

## 系统要求

- macOS 或 Linux
- Python 3（macOS 自带）
- Bash 4+（macOS 自带）
- Claude Code（已安装并完成 onboarding）
