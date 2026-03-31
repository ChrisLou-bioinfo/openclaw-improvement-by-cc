# Claude Code 逆向源码分析 — 效率提升清单

> 源码：https://github.com/claude-code-best/claude-code
> 规模：51万行 TypeScript，2754个源文件，323个工具
> 分析日期：2026-04-01
> 分析人：ClawLab_Geek (工牌005)

---

## 一、项目概况

| 维度 | 信息 |
|------|------|
| 语言 | TypeScript (Bun 运行时) |
| UI 框架 | Ink (React for CLI) 自研定制 fork |
| 模型 SDK | @anthropic-ai/sdk（深度耦合） |
| API 后端 | Anthropic Direct / AWS Bedrock / Google Vertex / Azure Foundry |
| GLM 兼容 | ✅ 已验证通过 `https://open.bigmodel.cn/api/anthropic` 可接入 |

---

## 二、效率提升清单（按优先级排列）

### 🔴 P0 — 立即可做，投入小见效快

| # | 功能 | 来源模块 | 描述 | 参考实现 |
|---|------|---------|------|---------|
| 1 | **HEARTBEAT 定时任务** | HEARTBEAT.md | 往 HEARTBEAT.md 添加检查项，让 OpenClaw 定时执行（如每天汇总任务、检查服务状态） | `src/tools/ScheduleCronTool/` |
| 2 | **超时自愈** | stopHooks.ts | exec 超时后自动检测进程状态，死循环→kill 重试，僵尸→清理 | `src/services/compact/autoCompact.ts` + `/stuck` skill |
| 3 | **session_memory 模板** | `src/services/SessionMemory/` | 标准化会话记忆格式：Current State / Task / Files / Workflow / Errors / Learnings / Worklog，限 12000 token | `sessionMemoryUtils.ts` 模板 |
| 4 | **Caffeinate 防休眠** | `src/services/preventSleep.ts` | 长任务时自动阻止 macOS 休眠（`caffeinate -i`，5分钟超时自动重启） | 直接抄 |
| 5 | **记忆新鲜度标注** | `src/memdir/memoryAge.ts` | 记忆超过1天自动附加"此记忆 X 天前，可能已过时，请验证"警告 | `memoryFreshnessText()` |

### 🟡 P1 — 短期可做，需要一定开发量

| # | 功能 | 来源模块 | 描述 | 参考实现 |
|---|------|---------|------|---------|
| 6 | **自动记忆提取** | `src/services/extractMemories/` | 每轮对话结束后，fork 子 agent 分析消息，自动提取值得保存的信息到 memory/ | `extractMemories.ts` + `prompts.ts` |
| 7 | **记忆分类体系** | `src/memdir/memoryTypes.ts` | 4种类型：user（用户画像）、feedback（偏好反馈）、project（项目知识）、reference（参考资料），每种有明确的保存/使用策略 | `MEMORY_TYPES` taxonomy |
| 8 | **语义记忆检索** | `src/memdir/findRelevantMemories.ts` | 用小模型从 memory 目录中选最相关的 5 条记忆注入上下文，附带新鲜度标注 | `scanMemoryFiles()` + sideQuery |
| 9 | **自动做梦（记忆整合）** | `src/services/autoDream/` | 每24h+5个session后，后台 fork agent 整理+修正+清理记忆，更新索引 | `consolidationPrompt.ts` 4阶段 |
| 10 | **Micro Compact** | `src/services/compact/microCompact.ts` | 不重新调API，直接将旧 tool result 替换为 `[cleared]` 标记，180k→40k 瞬间完成 | `COMPACTABLE_TOOLS` + `TIME_BASED_MC_CLEARED_MESSAGE` |
| 11 | **/stuck 自诊断** | `src/skills/bundled/stuck.ts` | 检测卡住的进程：高CPU→死循环，state D→I/O挂起，state T→Ctrl+Z，state Z→僵尸，RSS≥4G→内存泄漏 | 直接抄 |
| 12 | **Hook 系统** | `src/schemas/hooks.ts` | 4种hook：command(shell)/prompt(LLM)/http(POST)/agent(验证)，支持 `if` 条件匹配、`once`、`async`、`asyncRewake` | `HookCommandSchema` |
| 13 | **CLAUDE.md 4层加载** | `src/utils/claudemd.ts` | 系统级→用户级→项目级→本地级，支持 `@include` 指令、循环引用检测、.gitignore排除 | `getClaudeMds()` 优先级链 |
| 14 | **Tool Result 大小管理** | `src/constants/toolLimits.ts` | 单结果50k字符上限，超限自动持久化到磁盘，模型只看预览+路径 | `ContentReplacement` + `TOOL_RESULTS_SUBDIR` |
| 15 | **并行子 agent** | Batch Skill | 大任务自动拆分 N 个独立子任务并行 spawn，各自完成后汇总 | `src/skills/bundled/batch.ts` |
| 16 | **Agent 进度摘要** | `src/services/AgentSummary/` | 每30秒 fork 子 agent 为后台任务生成 3-5 词进度摘要 | `buildSummaryPrompt()` |
| 17 | **FileStateCache** | `src/utils/fileStateCache.ts` | LRU 缓存已读文件（100个/25MB），区分完整视图和部分视图，Edit 前强制 Re-read | `FileStateCache` class |

### 🟢 P2 — 中期规划，需要架构调整

| # | 功能 | 来源模块 | 描述 | 参考实现 |
|---|------|---------|------|---------|
| 18 | **Speculation 预执行** | `src/services/PromptSuggestion/speculation.ts` | 用户还在输入时，后台 fork agent 预判下一步并提前计算（只允许只读工具），匹配则直接复用 | `startSpeculation()` + overlay 目录 |
| 19 | **Magic Docs 自维护** | `src/services/MagicDocs/` | 以 `# MAGIC DOC:` 开头的 markdown 文件，被读取后自动后台更新，保持文档永远最新 | `prompts.ts` — 只更新有实质新内容的部分 |
| 20 | **Auto Compact（摘要压缩）** | `src/services/compact/` | 12个文件的完整压缩体系：auto→micro→reactive→snip→sessionMemory→compactWarning→grouping | `prompt.ts` `<analysis>` + `<summary>` 结构 |
| 21 | **Forked Agent（共享缓存）** | `src/utils/forkedAgent.ts` | 子 agent 完美复制父 agent 上下文，共享 prompt cache，独立追踪 usage | `CacheSafeParams` + `cloneFileStateCache()` |
| 22 | **Swarm 多 Agent 团队** | `src/utils/swarm/` + TeamTool | Team Lead + Worker 模式，支持 in-process 运行、权限桥接、颜色分配、模型选择 | `spawnInProcess.ts` + `teamHelpers.ts` |
| 23 | **Worktree 隔离** | `src/tools/EnterWorktreeTool/` | 每个任务在独立 git worktree 中运行，互不干扰，自动管理生命周期 | `src/utils/worktree.ts` |
| 24 | **Cron 调度系统** | ScheduleCronTool + /loop | 标准5字段 cron，支持持久化（跨session）、recurring/一次性、/loop 快捷语法 | `cronToHuman()` + `parseCronExpression()` |
| 25 | **Permission 预判（YOLO）** | `src/utils/permissions/yoloClassifier.ts` | 用 LLM 判断操作安全性，2阶段模式（fast+thinking），连续拒绝3次→降级询问 | `classifyYoloAction()` + `denialTracking` |
| 26 | **Direct Connect 服务器** | `src/server/` | OpenClaw 作为 WebSocket 服务器，IDE/SDK 直连，权限请求转发到聊天界面 | `directConnectManager.ts` + lockfile |
| 27 | **Inbox Poller（跨agent通信）** | `src/hooks/useInboxPoller.ts` | Agent 间消息轮询+转发，支持权限请求跨 teammate 转发，tmux 多窗口协作 | `TEAMMATE_MESSAGE_TAG` XML |
| 28 | **Plugin 系统** | `src/utils/plugins/` (44文件) | Marketplace（GitHub/npm/本地）、自动更新、依赖解析、安全校验、zip缓存、GCS支持 | `pluginLoader.ts` + `marketplaceManager.ts` |

### 🔵 P3 — 长期参考，设计思想级别

| # | 功能 | 来源模块 | 描述 | 参考实现 |
|---|------|---------|------|---------|
| 29 | **Tree-Sitter Bash 安全分析** | `src/utils/bash/treeSitterAnalysis.ts` | AST 级别的 shell 命令安全验证，比正则精确得多（引号上下文、复合结构） | 纯TS parser + 3449测试语料 |
| 30 | **Embedded Search Tools** | `src/utils/embeddedTools.ts` | bfs（find替代）和 ugrep（grep替代）嵌入二进制，通过 argv0 dispatch 调用 | `ShellSnapshot` + shell function shadow |
| 31 | **Bash Command Registry** | `src/utils/bash/specs/` | 7个内置命令的安全规范（sleep/timeout/alias/nohup/time/srun/pyright），每个有 isDangerous/isCommand 属性 | `registry.ts` + `CommandSpec` type |
| 32 | **VCR 录制回放** | `src/services/vcr.ts` | 完整录制 API 调用（messages + usage + cost），测试时可回放 | `withTokenCountVCR()` |
| 33 | **GrowthBook A/B** | `src/services/analytics/growthbook.ts` | 每个功能 feature flag 控制，灰度发布，`CACHED_MAY_BE_STALE` 版本接受1次延迟 | `checkStatsigFeatureGate()` |
| 34 | **Startup Optimization** | `src/main.tsx` | MDM/Keychain/MCP 在 module import 时并行触发，省 ~65ms 启动时间 | `startMdmRawRead()` + `startKeychainPrefetch()` |
| 35 | **Dangerous Patterns 检测** | `src/utils/permissions/dangerousPatterns.ts` | 即使 allow 规则写了 `Bash(python:*)`，系统也检测到是危险前缀并自动剥离 | `CROSS_PLATFORM_CODE_EXEC` |
| 36 | **Shadowed Rule Detection** | `src/utils/permissions/shadowedRuleDetection.ts` | 检测互相矛盾的权限规则（allow 被 deny 遮蔽），自动告警+修复建议 | `DetectUnreachableRulesOptions` |
| 37 | **File History** | `src/utils/fileHistory.ts` | 文件修改的完整历史记录，支持 VSCode 通知、session snapshot | `recordFileHistorySnapshot()` |
| 38 | **Config 锁机制** | `src/utils/config.ts` (1817行) | file lock 防并发写入，watchFile 实时响应配置变更，重入保护 | `lockfile.ts` + `insideGetConfig` guard |
| 39 | **Companion 宠物系统** | `src/buddy/` | 18种ASCII宠物，稀有度系统，基于 session ID 生成，多帧idle动画 | `sprites.ts` + `companion.ts` |
| 40 | **Computer Use** | `src/utils/computerUse/` | Rust+enigo 控制鼠标键盘，Swift 截屏，MCP 暴露工具，屏蔽终端截图 | `executor.ts` + `mcpServer.ts` |
| 41 | **Teleport 远程环境** | `src/utils/teleport/` | 云端开发环境（anthropic_cloud/byoc/bridge），git bundle 打包上传 | `gitBundle.ts` + `environments.ts` |
| 42 | **Ink 自研终端引擎** | `src/ink/` | Yoga 布局、双向文本、ANSI换行、渲染优化、搜索高亮、虚拟滚动 | `layout/engine.ts` + `render-to-screen.ts` |
| 43 | **27种权限UI组件** | `src/components/permissions/` | 每种工具独立的权限请求界面，统一的 PermissionDialog 框架 | `PermissionPrompt.tsx` + 各 `*PermissionRequest` |
| 44 | **Fingerprint 验证** | `src/utils/fingerprint.ts` | `sha256(salt + 首条消息)` 生成对话指纹，后端验证防重放 | `FINGERPRINT_SALT = '59cf53e54c78'` |

---

## 三、核心架构设计模式

### 3.1 一切皆可 Fork
记忆提取、做梦、推测、Agent Summary 全都用 forked agent。父 agent 的 prompt cache、file state、权限状态完整复制给子 agent，子 agent 独立运行互不干扰。

### 3.2 缓存为王
- Prompt cache 共享（forked agent）
- LRU FileStateCache（100个/25MB）
- GrowthBook stale cache
- Keychain prefetch 并行
- Marketplace manifest 本地缓存

### 3.3 渐进式安全（4层防御）
```
Layer 1: YOLO Classifier → LLM 判断安全性
Layer 2: Dangerous Patterns → 危险前缀自动剥离
Layer 3: Shadowed Rules → 矛盾规则告警
Layer 4: Denial Tracking → 连续3次拒绝 → 降级询问
```

### 3.4 永不丢上下文
```
micro compact（清旧结果）→ auto compact（摘要）→ snip（截断）→ session memory（持久化）→ auto dream（定期整合）
```

### 3.5 并行启动
MDM、Keychain、MCP registry 在 module import 时并行触发，到真正需要时 await（大概率已完成），省 ~65ms。

### 3.6 Feature Flag 一切
所有功能通过 GrowthBook 控制，灰度发布，出问题一键关闭。

---

## 四、实施建议

### 第一阶段（本周）
- [ ] 配置 HEARTBEAT.md 定时任务
- [ ] 实现 exec 超时自愈
- [ ] 标准化 session memory 模板
- [ ] 记忆新鲜度标注

### 第二阶段（1-2周）
- [ ] 自动记忆提取（每轮对话后 fork）
- [ ] 语义记忆检索（小模型选 5 条）
- [ ] Micro compact（清旧 tool result）
- [ ] Hook 系统（command/prompt/http/agent）
- [ ] CLAUDE.md 多层加载

### 第三阶段（1个月）
- [ ] Auto Dream 记忆整合
- [ ] Magic Docs 自维护
- [ ] Speculation 预执行
- [ ] 并行子 agent（Batch 模式）
- [ ] Agent 进度摘要

### 第四阶段（长期）
- [ ] Swarm 多 Agent 团队
- [ ] Plugin Marketplace
- [ ] Permission YOLO Classifier
- [ ] Direct Connect 服务器模式

---

## 五、关键代码路径索引

| 模块 | 路径 | 核心文件 |
|------|------|---------|
| 对话引擎 | `src/query/` | `deps.ts`, `stopHooks.ts`, `tokenBudget.ts` |
| 记忆系统 | `src/memdir/` | `memdir.ts`, `findRelevantMemories.ts`, `memoryTypes.ts` |
| 记忆提取 | `src/services/extractMemories/` | `extractMemories.ts`, `prompts.ts` |
| 记忆整合 | `src/services/autoDream/` | `autoDream.ts`, `consolidationPrompt.ts` |
| 压缩系统 | `src/services/compact/` | `microCompact.ts`, `autoCompact.ts`, `prompt.ts` |
| 权限系统 | `src/utils/permissions/` | `yoloClassifier.ts`, `dangerousPatterns.ts` |
| 工具系统 | `src/Tool.ts` (792行) | 通用工具基类 |
| Hook 系统 | `src/schemas/hooks.ts` | 4种 hook schema |
| Fork Agent | `src/utils/forkedAgent.ts` | 共享缓存子 agent |
| 预执行 | `src/services/PromptSuggestion/speculation.ts` | 推测性预计算 |
| 自维护文档 | `src/services/MagicDocs/` | `magicDocs.ts`, `prompts.ts` |
| 上下文构建 | `src/context.ts` | `getGitStatus()`, `getUserContext()`, `getSystemContext()` |
| Bash 安全 | `src/utils/bash/` | `treeSitterAnalysis.ts`, `bashParser.ts`, `specs/` |
| Plugin | `src/utils/plugins/` (44文件) | `pluginLoader.ts`, `marketplaceManager.ts` |
| Swarm | `src/utils/swarm/` | `spawnInProcess.ts`, `teamHelpers.ts` |

---

*本文档基于 claude-code-best/claude-code 逆向项目分析，仅用于学习和技术参考。*
