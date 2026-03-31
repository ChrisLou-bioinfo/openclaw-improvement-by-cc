#!/bin/bash
# cron-runner.sh — 轻量 Cron 调度器
# shellcheck source=env.sh
[ -f "$(dirname "$0")/env.sh" ] && . "$(dirname "$0")/env.sh"
# 每次被 HEARTBEAT 调用时检查是否到时间执行任务
# 用法: bash scripts/cron-runner.sh
# 任务定义在 $WORKSPACE/.cron-tasks

CRON_FILE="${WORKSPACE:-$HOME/.openclaw/$(basename $(pwd))}/.cron-tasks"

if [ ! -f "$CRON_FILE" ]; then
    # 创建示例
    cat > "$CRON_FILE" << 'EOF'
# .cron-tasks — 任务调度定义
# 格式: "分 时 日 月 周 | 脚本路径 | 描述"
# 简化：只检查 时:分 是否匹配当前时间

# --- 每日任务 ---
# 00 18 | bash scripts/daily-summary.sh | 每日汇总
# 00 09 | bash scripts/preflight.sh | 晨间预检
# 00 12 | bash scripts/memory-health.sh | 午间记忆检查

# --- 当前时间示例 ---
# * * | bash scripts/agent-progress.sh | 每分钟（调试用）

EOF
    echo "Created .cron-tasks with examples. Edit it to add your scheduled tasks."
    exit 0
fi

HOUR=$(date +%H)
MINUTE=$(date +%M)
NOW="${HOUR}:${MINUTE}"

echo "=== Cron Runner ==="
echo "Current time: $NOW"
echo ""

RAN=0

while IFS= read -r line; do
    # 跳过空行和注释
    [ -z "$line" ] && continue
    [[ "$line" == \#* ]] && continue

    # 解析格式: "分 时 | 脚本 | 描述"
    IFS='|' read -r schedule script desc <<< "$line"
    schedule=$(echo "$schedule" | xargs)
    script=$(echo "$script" | xargs)
    desc=$(echo "$desc" | xargs)

    [ -z "$schedule" ] && continue

    # 解析 schedule
    S_MIN=$(echo "$schedule" | awk '{print $1}')
    S_HOUR=$(echo "$schedule" | awk '{print $2}')

    # 匹配检查
    match=false
    if [ "$S_MIN" = "*" ] && [ "$S_HOUR" = "*" ]; then
        match=true  # 每分钟
    elif [ "$S_MIN" = "$MINUTE" ] && [ "$S_HOUR" = "$HOUR" ]; then
        match=true  # 精确匹配
    elif [ "$S_MIN" = "$MINUTE" ] && [ "$S_HOUR" = "*" ]; then
        match=true  # 每小时
    fi

    if $match; then
        echo "⏰ [$NOW] Running: $desc"
        echo "   Script: $script"
        eval "$script" 2>&1 | head -10
        echo ""
        RAN=$((RAN + 1))
    fi
done < "$CRON_FILE"

if [ "$RAN" -eq 0 ]; then
    echo "No tasks scheduled for $NOW"
fi

echo "=== Done ==="
