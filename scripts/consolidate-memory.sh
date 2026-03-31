#!/bin/bash
# consolidate-memory.sh — 记忆整合（Auto-Dream 简化版）
# shellcheck source=env.sh
[ -f "$(dirname "$0")/env.sh" ] && . "$(dirname "$0")/env.sh"
# 扫描最近的记忆，检查是否有重复、矛盾、过时内容，给出整理建议

MEMORY_DIR="${1:-${WORKSPACE:-$HOME/.openclaw/$(basename $(pwd))}/memory}"
MEMORY_MD="${2:-${WORKSPACE:-$HOME/.openclaw/$(basename $(pwd))}/MEMORY.md}"

echo "=== Memory Consolidation Report ==="
echo ""

# 1. 检查重复主题
echo "--- Potential Duplicates ---"
find "$MEMORY_DIR" -name "*.md" -maxdepth 1 | while read -r f; do
    # 提取关键词（文件名中 .md 前的内容）
    base=$(basename "$f" .md)
    # 检查是否有相似文件名
    similar=$(find "$MEMORY_DIR" -name "*.md" -maxdepth 1 | while read -r other; do
        other_base=$(basename "$other" .md)
        if [ "$base" != "$other_base" ]; then
            # 简单前缀匹配
            for prefix in "${base%-*}"; do
                if [[ "$other_base" == *"$prefix"* ]] || [[ "$base" == *"${other_base%-*}"* ]]; then
                    echo "$other_base"
                fi
            done
        fi
    done | head -1)
    if [ -n "$similar" ]; then
        echo "  📋 $base ↔ $similar"
    fi
done

echo ""

# 2. 检查 MEMORY.md 索引完整性
echo "--- Index Status ---"
indexed=$(grep -c "\.md" "$MEMORY_MD" 2>/dev/null || echo 0)
total=$(find "$MEMORY_DIR" -name "*.md" -maxdepth 1 | wc -l | tr -d ' ')
echo "  Indexed: $indexed / Total: $total"
if [ "$indexed" -lt "$total" ]; then
    missing=$((total - indexed))
    echo "  ⚠️  $missing files not indexed"
fi

echo ""
echo "--- Index Lines Check ---"
lines=$(wc -l < "$MEMORY_MD" | tr -d ' ')
echo "  Current: $lines lines (limit: 200)"
if [ "$lines" -gt 180 ]; then
    echo "  ⚠️  Approaching limit, consider pruning"
fi

echo ""
echo "--- Size Check ---"
size=$(wc -c < "$MEMORY_MD" | tr -d ' ')
echo "  Size: $((size / 1024 ))KB (limit: 25KB)"
if [ "$size" -gt 23000 ]; then
    echo "  ⚠️  Approaching size limit"
fi

echo ""
echo "=== Consolidation Suggestions ==="
echo "1. Merge duplicate topic files"
echo "2. Remove or update memories that contradict current state"
echo "3. Prune verbose index entries (keep under ~150 chars per line)"
echo "4. Convert relative dates ('yesterday', 'last week') to absolute dates"
echo "=== Done ==="
