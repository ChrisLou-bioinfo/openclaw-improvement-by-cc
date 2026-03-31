#!/bin/bash
# env.sh — 通用环境变量（所有脚本 source 此文件）
# 自动检测当前 workspace 目录，无需硬编码

# 检测 workspace：优先用环境变量，否则自动发现
if [ -z "$WORKSPACE" ]; then
    # 方法1: 从脚本位置推导（scripts/ 在 workspace 下）
    SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
    if [ -d "$SCRIPT_DIR" ]; then
        WORKSPACE="$(dirname "$SCRIPT_DIR")"
    fi
fi

if [ -z "$WORKSPACE" ] || [ ! -d "$WORKSPACE" ]; then
    # 方法2: 查找包含 SOUL.md 的目录
    WORKSPACE="$(find "$HOME/.openclaw" -maxdepth 2 -name "SOUL.md" -exec dirname {} \; 2>/dev/null | head -1)"
fi

if [ -z "$WORKSPACE" ]; then
    WORKSPACE="$HOME/.openclaw/workspace"
fi

MEMORY_DIR="${MEMORY_DIR:-$WORKSPACE/memory}"
MEMORY_MD="${MEMORY_MD:-$WORKSPACE/MEMORY.md}"
CRON_FILE="${CRON_FILE:-$WORKSPACE/.cron-tasks}"
