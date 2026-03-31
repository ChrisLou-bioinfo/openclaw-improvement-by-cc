#!/bin/bash
# daily-summary.sh — 每日工作汇总
# shellcheck source=env.sh
[ -f "$(dirname "$0")/env.sh" ] && . "$(dirname "$0")/env.sh"
# 扫描当天的记忆和任务完成情况

MEMORY_DIR="${WORKSPACE:-$HOME/.openclaw/$(basename $(pwd))}/memory"
TODAY=$(date +%Y-%m-%d)

echo "📋 Daily Summary — $TODAY"
echo "========================"
echo ""

# 今天新增的记忆文件
echo "📝 New Memories Today:"
today_files=$(find "$MEMORY_DIR" -name "${TODAY}*" -o -newer "$MEMORY_DIR/$(date -v-1d +%Y-%m-%d).md" 2>/dev/null | head -10)
if [ -z "$today_files" ]; then
    echo "  (none)"
else
    echo "$today_files" | while read -r f; do
        title=$(head -3 "$f" | grep -i "^title:" | sed 's/^title: *//i')
        if [ -z "$title" ]; then
            title=$(basename "$f" .md)
        fi
        echo "  ✅ $title"
    done
fi

echo ""
echo "📊 Memory Stats:"
total=$(find "$MEMORY_DIR" -name "*.md" -maxdepth 1 | wc -l | tr -d ' ')
echo "  Total memory files: $total"
echo "  Today's additions: $(echo "$today_files" | grep -c . 2>/dev/null || echo 0)"

echo ""
echo "🔧 Pending:"
echo "  Run: bash scripts/memory-health.sh — to check stale memories"
echo "  Run: bash scripts/consolidate-memory.sh — to consolidate duplicates"
