#!/bin/bash
# auto-dream.sh — 自动记忆整合（Auto-Dream 简化版）
# shellcheck source=env.sh
[ -f "$(dirname "$0")/env.sh" ] && . "$(dirname "$0")/env.sh"
# 分析最近记忆，检测矛盾、过时内容，生成整合建议
# 用法: bash scripts/auto-dream.sh

MEMORY_DIR="${WORKSPACE:-$HOME/.openclaw/$(basename $(pwd))}/memory"
MEMORY_MD="${WORKSPACE:-$HOME/.openclaw/$(basename $(pwd))}/MEMORY.md"
DAYS=7
NOW=$(date +%s)
CHANGES=0

echo "=== Auto-Dream: Memory Consolidation ==="
echo ""

# Phase 1: Orient — 了解现有记忆状态
echo "[Phase 1] Orienting..."
total=$(find "$MEMORY_DIR" -name "*.md" -maxdepth 1 | wc -l | tr -d ' ')
stale=$(find "$MEMORY_DIR" -name "*.md" -maxdepth 1 | while read f; do
    mtime=$(stat -f %m "$f" 2>/dev/null || stat -c %Y "$f" 2>/dev/null)
    age=$(( (NOW - mtime) / 86400 ))
    [ "$age" -gt "$DAYS" ] && echo "$f"
done | wc -l | tr -d ' ')
echo "  Total: $total | Stale (>${DAYS}d): $stale"

# Phase 2: Check for content issues
echo ""
echo "[Phase 2] Scanning for issues..."

# 检查日期相关内容（relative dates that should be absolute）
echo "  Checking relative date references..."
find "$MEMORY_DIR" -name "*.md" -maxdepth 1 | while read f; do
    if grep -qiE "yesterday|last week|last month|前几天|上周|上个月" "$f"; then
        echo "  ⚠️  $(basename "$f") — contains relative date, should be absolute"
        CHANGES=$((CHANGES + 1))
    fi
done

# 检查 session key 格式的旧文件（需要清理）
echo "  Checking for raw session dumps..."
find "$MEMORY_DIR" -name "*.md" -maxdepth 1 | while read f; do
    if head -3 "$f" | grep -q "Session Key:\|Session ID:\|Source:"; then
        echo "  📋 $(basename "$f") — raw session dump, should be condensed"
        CHANGES=$((CHANGES + 1))
    fi
done

# Phase 3: Consolidation suggestions
echo ""
echo "[Phase 3] Consolidation suggestions..."

# 主题聚类
echo "  Topic clusters:"
for keyword in "claude\|claude-code" "model\|模型\|glm\|qwen" "youtube\|视频\|渲染" "auth\|login\|认证" "matrix\|im\|飞书"; do
    count=$(grep -rl "$keyword" "$MEMORY_DIR"/*.md 2>/dev/null | wc -l | tr -d ' ')
    if [ "$count" -gt 0 ]; then
        echo "    \"$keyword\" — $count files"
    fi
done

# Phase 4: Index maintenance
echo ""
echo "[Phase 4] Index maintenance..."
if [ -f "$MEMORY_MD" ]; then
    indexed=$(grep -c "\.md" "$MEMORY_MD" 2>/dev/null || echo 0)
    lines=$(wc -l < "$MEMORY_MD" | tr -d ' ')
    size=$(wc -c < "$MEMORY_MD" | tr -d ' ')
    echo "  Indexed: $indexed / $total | Lines: $lines/200 | Size: $((size/1024))KB/25KB"
fi

echo ""
echo "=== Dream Complete ==="
echo "Changes needed: $CHANGES"
if [ "$CHANGES" -gt 0 ]; then
    echo "⚠️  Run manual review: update relative dates, condense session dumps"
fi
