#!/bin/bash
# batch-runner.sh — 批量并行任务模板
# shellcheck source=env.sh
[ -f "$(dirname "$0")/env.sh" ] && . "$(dirname "$0")/env.sh"
# 将任务列表并行分配给子 agent，汇总结果
# 用法: bash scripts/batch-runner.sh tasks.txt
# tasks.txt 格式: 每行一个任务描述

TASKS_FILE="${1:-}"

if [ -z "$TASKS_FILE" ] || [ ! -f "$TASKS_FILE" ]; then
    echo "Usage: bash scripts/batch-runner.sh tasks.txt"
    echo ""
    echo "tasks.txt format (one task per line):"
    echo "  检查 nginx 配置是否有语法错误"
    echo "  查看磁盘使用情况"
    echo "  测试数据库连接"
    exit 1
fi

TASKS=()
while IFS= read -r line || [ -n "$line" ]; do
    [ -z "$line" ] || [[ "$line" == \#* ]] && continue
    TASKS+=("$line")
done < "$TASKS_FILE"

TOTAL=${#TASKS[@]}
echo "=== Batch Runner ==="
echo "Tasks: $TOTAL"
echo ""

if [ "$TOTAL" -eq 0 ]; then
    echo "No tasks to run."
    exit 0
fi

# 输出 JSON 格式任务列表（供 OpenClaw sessions_spawn 使用）
echo "📋 Task List:"
for i in "${!TASKS[@]}"; do
    echo "  [$((i+1))/$TOTAL] ${TASKS[$i]}"
done

echo ""
echo "💡 To execute in parallel, use OpenClaw sessions_spawn for each task."
echo "   Example prompt for each:"
echo ""
for i in "${!TASKS[@]}"; do
    echo "  # Task $((i+1))"
    echo "  sessions_spawn task=\"${TASKS[$i]}\" mode=run runtime=subagent"
    echo ""
done

echo "⚠️  For safety, review each task before spawning."
echo "   Set runTimeoutSeconds per task (default 120s)."
