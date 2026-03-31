#!/bin/bash
# memory-health.sh — 记忆健康检查
# shellcheck source=env.sh
[ -f "$(dirname "$0")/env.sh" ] && . "$(dirname "$0")/env.sh"
# 扫描 memory/ 目录，报告过时记忆，生成维护建议

MEMORY_DIR="${1:-${WORKSPACE:-$HOME/.openclaw/$(basename $(pwd))}/memory}"
STALE_DAYS=7
NOW=$(date +%s)

echo "=== Memory Health Report ==="
echo "Time: $(date)"
echo "Total files: $(find "$MEMORY_DIR" -name "*.md" -maxdepth 1 | wc -l | tr -d ' ')"
echo ""

echo "--- Stale Memories (> ${STALE_DAYS} days) ---"
while IFS= read -r file; do
    if [ -f "$file" ]; then
        mtime=$(stat -f %m "$file" 2>/dev/null || stat -c %Y "$file" 2>/dev/null)
        if [ -n "$mtime" ]; then
            age_days=$(( (NOW - mtime) / 86400 ))
            if [ "$age_days" -gt "$STALE_DAYS" ]; then
                echo "  ⚠️  $(basename "$file") — ${age_days} days old"
            fi
        fi
    fi
done < <(find "$MEMORY_DIR" -name "*.md" -maxdepth 1)

echo ""
echo "--- Orphan Files (not in MEMORY.md index) ---"
MEMORY_MD="${WORKSPACE:-$HOME/.openclaw/$(basename $(pwd))}/MEMORY.md"
if [ -f "$MEMORY_MD" ]; then
    while IFS= read -r file; do
        basename_file=$(basename "$file")
        if ! grep -q "$basename_file" "$MEMORY_MD" 2>/dev/null; then
            echo "  📄 $basename_file — not indexed"
        fi
    done < <(find "$MEMORY_DIR" -name "*.md" -maxdepth 1)
fi

echo ""
echo "--- Missing Frontmatter ---"
while IFS= read -r file; do
    if ! head -5 "$file" | grep -qi "^---\|^title:\|^description:\|^type:"; then
        echo "  ❌ $(basename "$file") — missing frontmatter"
    fi
done < <(find "$MEMORY_DIR" -name "*.md" -maxdepth 1)

echo ""
echo "=== Check Complete ==="
