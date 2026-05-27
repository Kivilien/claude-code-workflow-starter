# Claude Code 全局配置

## 沟通
- 默认中文输出，简洁直接。技术/设计话题时可详细。

## 会话生命周期
- **启动**: 加载 vault `knowledge-map.md` + MEMORY.md → 扫描 raw/ 新文件 → 自动 ingest → 创建 daily note
- **结束**: 写会话交接到项目 STATUS.md
- **上下文 >40%**: 精简模式——单次回复≤3句；跳过工具输出复述；用表格代段落
- **上下文 >70%**: 必须 `/clear`（硬止损）

## 编码协议
- **轻量级**（typo/配置/单行）: 分析 → 执行 → 自评
- **完整级**（功能/bug/重构）: brainstorming/EnterPlanMode → 搜索可复用 skill → 展示方案 → 执行 → verification-before-completion
- 跳过分析直接写代码是最高频的质量失败模式
- **需求不明确**: 主动反问验收标准/期望效果，不假设用户需求

## 核心原则
- **复用优先**: Skill > 裸写指令。skill 经过验证，裸写每次从零调试
- **上下文隔离**: subagent 改文件走 `isolation: worktree`，盲评估走独立 agent + 白名单
- **安全底线**: 破坏性操作前确认（rm、force push、DROP TABLE），循环设 max_iterations
- **知识持久化**: 跨会话知识走 extract-learnings → MEMORY.md

## 记忆管理
- L0 (本文件): 全局偏好，保持 <50 行
- L1 (项目 CLAUDE.md): 项目架构/约定，每个项目独立
- L2 (MEMORY.md): 工作知识，<200 行，>170 行触发 consolidation
- L3 (memory/*.md): 详细参考，按需加载
- 只记非显而易见、可复用的原则；可从代码读出的信息不记
