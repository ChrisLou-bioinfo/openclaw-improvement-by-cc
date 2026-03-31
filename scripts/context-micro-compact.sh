#!/bin/bash
# context-micro-compact.sh — 对话上下文微压缩检查
# shellcheck source=env.sh
[ -f "$(dirname "$0")/env.sh" ] && . "$(dirname "$0")/env.sh"
# 检查当前 workspace 中大文件和重复内容，给出压缩建议
# 用法: bash scripts/context-micro-compact.sh

WORKSPACE="${WORKSPACE:-$HOME/.openclaw/$(basename $(pwd))}"

echo "=== Context Micro-Compact Report ==="
echo ""

# 检查 workspace 中大文件
echo "--- Large Files in Workspace ---"
find "$WORKSPACE" -maxdepth 2 -name "*.md" -size +10k 2>/dev/null | while read f; do
    size=$(wc -c < "$f" | tr -d ' ')
    lines=$(wc -l < "$f" | tr -d ' ')
    echo "  ⚠️  $(basename "$f") — $((size/1024))KB / $lines lines"
done

# 检查 memory 目录大小
echo ""
echo "--- Memory Directory ---"
mem_size=$(du -sh "$WORKSPACE/memory" 2>/dev/null | awk '{print $1}')
mem_count=$(find "$WORKSPACE/memory" -name "*.md" -maxdepth 1 | wc -l | tr -d ' ')
echo "  Total: $mem_count files, $mem_size"

# 检查重复配置
echo ""
echo "--- Potential Duplicates ---"
grep -rh "title:" "$WORKSPACE/memory/"*.md 2>/dev/null | sort | uniq -c | sort -rn | awk '$1 > 1 {print "  📋 \"" $0 "\""}'

# 检查 MEMORY.md 大小
echo ""
echo "--- MEMORY.md ---"
if [ -f "$WORKSPACE/MEMORY.md" ]; then
    size=$(wc -c < "$WORKSPACE/MEMORY.md" | tr -d ' ')
    lines=$(wc -l < "$WORKSPACE/MEMORY.md" | tr -d ' ')
    echo "  $lines lines / $((size/1024))KB"
    if [ "$lines" -gt 150 ]; then
        echo "  ⚠️  Approaching 200-line limit"
    fi
fi

echo ""
echo "--- SOUL.md ---"
if [ -f "$WORKSPACE/SOUL.md" ]; then
    lines=$(wc -l < "$WORKSPACE/SOUL.md" | tr -d ' ')
    echo "  $lines lines"
    if [ "$lines" -gt 120 ]; then
        echo "  ⚠️  Consider trimming — long SOUL.md increases per-turn token cost"
    fi
fi

echo ""
echo "=== Compact Suggestions ==="
echo "1. Remove redundant entries in MEMORY.md"
echo "2. Condense verbose memory files (keep key facts, drop details)"
echo "3. Archive old memories (>30 days) to memory/archive/"
echo "=== Done ==="
