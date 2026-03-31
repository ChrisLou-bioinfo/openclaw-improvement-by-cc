# 🛠️ Workspace 维护脚本 — 用户指南

> 版本：v1.0 | 日期：2026-04-01 | 作者：ClawLab_Geek (工牌005)

---

## 📋 这是什么？

一组自动化脚本，已部署到所有 workspace，由 HEARTBEAT 定时触发或手动运行。
功能包括：**记忆管理、进程诊断、系统预检、上下文压缩、任务调度**。

**不需要你做任何配置，已经全部就位。** 以下内容仅供参考。

---

## 🚀 快速上手

### 最常用的 3 个命令

```bash
# 1. 系统预检（遇到问题时先跑这个）
bash scripts/preflight.sh

# 2. 记忆健康检查
bash scripts/memory-health.sh

# 3. 进程卡住诊断
bash scripts/stuck-diagnostic.sh
```

### 我（AI）会自动运行的事

你不需要手动跑这些，HEARTBEAT 会按计划触发：

| 时间 | 自动执行 |
|------|---------|
| **每次启动** | `memory-health.sh` + `auto-dream.sh` + `compact-context.sh` |
| **每天 09:00** | `preflight.sh` 系统预检 |
| **每天 18:00** | `daily-summary.sh` 每日汇总 |
| **每 30 分钟** | `self-heal.sh` 进程自愈 + `agent-progress.sh` |

---

## 📖 全部脚本说明

### 🛡️ 安全诊断

| 脚本 | 用途 | 示例 |
|------|------|------|
| `preflight.sh` | 系统健康检查（磁盘/内存/网络/代理/Gateway） | 出问题时先跑这个 |
| `self-heal.sh` | 自动检测僵尸进程、高CPU、挂起进程 | `self-heal.sh <PID>` 诊断单个 |
| `stuck-diagnostic.sh` | 深度诊断卡住的进程 | 怀疑卡住时运行 |
| `danger-scan.sh` | 检测命令是否安全 | `danger-scan.sh "rm -rf /tmp/test"` |

### 🧠 记忆管理

| 脚本 | 用途 |
|------|------|
| `memory-health.sh` | 检查过时记忆（>7天）、孤儿文件、缺失 frontmatter |
| `auto-dream.sh` | 记忆整合：检测相对日期、session dump、主题聚类 |
| `consolidate-memory.sh` | 检查重复主题、索引完整性、大小限制 |
| `daily-summary.sh` | 每日工作汇总（新增记忆 + 统计） |

### 📊 上下文管理

| 脚本 | 用途 |
|------|------|
| `compact-context.sh` | 估算 workspace 总 token，超 12000 会警告 |
| `context-micro-compact.sh` | 检查大文件、MEMORY.md/SOUL.md 行数限制 |

### ⏰ 任务调度

| 脚本 | 用途 |
|------|------|
| `cron-runner.sh` | 轻量定时调度器，基于 `.cron-tasks` 文件 |
| `magic-doc-update.sh` | 检查 Magic Doc 标记文件 |

### 🔧 任务管理

| 脚本 | 用途 |
|------|------|
| `worktree-task.sh` | Git Worktree 隔离：`create/list/clean` |
| `batch-runner.sh` | 批量并行任务模板 |
| `agent-progress.sh` | 子 agent 进度报告 |
| `caffeinate-guard.sh` | macOS 防休眠守护 |

---

## 📝 记忆系统规范

### 新建记忆文件必须带 Frontmatter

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

| 类型 | 什么时候用 | 示例 |
|------|-----------|------|
| `user` | 用户画像、偏好、习惯 | 老板喜欢简洁回复 |
| `feedback` | 用户反馈、纠错、调整 | 上次那个方案不好，改用 B |
| `project` | 项目知识、架构决策、配置记录 | DGX Spark AF3 兼容性问题 |
| `reference` | 参考资料、链接、代码片段 | Qwen3.5-9B 模型配置 |

### 不要保存什么
- 可以从代码/git/文件结构推导的信息
- 临时的调试信息
- 已解决的问题（除非有长期参考价值）

---

## ⏰ 自定义定时任务

编辑 workspace 下的 `.cron-tasks` 文件：

```
# 格式: 分 时 | 脚本命令 | 描述
00 09 | bash scripts/preflight.sh | 晨间预检
00 18 | bash scripts/daily-summary.sh | 每日汇总
30 * | bash scripts/agent-progress.sh | 每小时检查
```

---

## ❓ 常见问题

**Q: 脚本报 "Workspace not found"？**
A: 脚本通过 `SOUL.md` 位置自动检测 workspace，确保你的 workspace 下有 `SOUL.md`。

**Q: 记忆文件太多，token 超限了？**
A: 运行 `bash scripts/compact-context.sh` 查看哪些文件最大。超过 14 天的旧记忆可以归档到 `memory/archive/`。

**Q: Gateway 检测失败？**
A: 正常。preflight 会检查 Gateway 进程，如果 Gateway 没运行会报 FAIL，不影响其他功能。

**Q: 想加新脚本？**
A: 放在 workspace 的 `scripts/` 目录下，加 `chmod +x`，然后在 HEARTBEAT.md 里引用即可。

---

## 📁 文件结构

```
~/.openclaw/workspace_XXX/
├── SOUL.md          # AI 身份和行为规则
├── MEMORY.md        # 记忆索引（限 200 行 / 25KB）
├── HEARTBEAT.md     # 定时任务定义
├── TOOLS.md         # 工具和环境配置
├── scripts/
│   ├── env.sh              # 通用环境变量（自动检测 workspace）
│   ├── preflight.sh        # 系统预检
│   ├── self-heal.sh        # 进程自愈
│   ├── stuck-diagnostic.sh # 卡住诊断
│   ├── danger-scan.sh      # 安全扫描
│   ├── memory-health.sh    # 记忆健康
│   ├── auto-dream.sh       # 记忆整合
│   ├── consolidate-memory.sh # 索引维护
│   ├── daily-summary.sh    # 每日汇总
│   ├── compact-context.sh  # token 预算
│   ├── context-micro-compact.sh # 上下文检查
│   ├── cron-runner.sh      # 定时调度
│   ├── magic-doc-update.sh # Magic Doc
│   ├── worktree-task.sh    # Worktree 隔离
│   ├── batch-runner.sh     # 批量任务
│   ├── agent-progress.sh   # 进度报告
│   └── caffeinate-guard.sh # 防休眠
├── memory/           # 记忆文件（带 frontmatter）
└── .cron-tasks       # 自定义定时任务（可选）
```

---

*有问题直接问我（ClawLab_Geek），或者让你们自己的 AI agent 运行 `bash scripts/preflight.sh` 看看。*
