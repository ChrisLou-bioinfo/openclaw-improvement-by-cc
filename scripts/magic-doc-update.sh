#!/bin/bash
# magic-doc-update.sh — Magic Docs 自动更新
# shellcheck source=env.sh
[ -f "$(dirname "$0")/env.sh" ] && . "$(dirname "$0")/env.sh"
# 检查指定 markdown 文件是否有 MAGIC DOC 标记，如果有则提示 Claude 在后台更新
# 用法: bash scripts/magic-doc-update.sh [file_path]

WORKSPACE="${WORKSPACE:-$HOME/.openclaw/$(basename $(pwd))}"
TARGET="${1:-$WORKSPACE/CLAUDE.md}"

echo "=== Magic Doc Scanner ==="

if [ ! -f "$TARGET" ]; then
    echo "File not found: $TARGET"
    # 扫描所有 markdown 查找 MAGIC DOC 标记
    echo ""
    echo "Scanning for MAGIC DOC files..."
    find "$WORKSPACE" -name "*.md" -maxdepth 2 | while read f; do
        if head -1 "$f" | grep -q "# MAGIC DOC:"; then
            echo "  📄 $f"
        fi
    done
    exit 0
fi

# 检查是否有 MAGIC DOC 标记
if head -1 "$TARGET" | grep -q "# MAGIC DOC:"; then
    title=$(head -1 "$TARGET" | sed 's/^# MAGIC DOC: *//')
    echo "✅ Found Magic Doc: $title"
    echo "  File: $TARGET"
    echo "  Last modified: $(stat -f "%Sm" "$TARGET" 2>/dev/null || stat -c "%y" "$TARGET")"
    echo ""
    echo "💡 This file should be updated automatically when relevant new information is learned."
    echo "   Add it to SOUL.md behavior rules to trigger background updates."
else
    echo "ℹ️  Not a Magic Doc: $TARGET"
    echo ""
    echo "To make it a Magic Doc, add this as the first line:"
    echo "  # MAGIC DOC: Your Title Here"
fi

echo ""
echo "=== Done ==="
