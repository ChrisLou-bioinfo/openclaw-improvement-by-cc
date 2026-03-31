#!/bin/bash
# compact-context.sh — 对话上下文手动压缩
# shellcheck source=env.sh
[ -f "$(dirname "$0")/env.sh" ] && . "$(dirname "$0")/env.sh"
# 分析当前 MEMORY.md 和 memory/ 的总 token 估算，给出压缩建议
# 用法: bash scripts/compact-context.sh

MEMORY_DIR="${WORKSPACE:-$HOME/.openclaw/$(basename $(pwd))}/memory"
MEMORY_MD="${WORKSPACE:-$HOME/.openclaw/$(basename $(pwd))}/MEMORY.md"

echo "=== Context Compact Analysis ==="
echo ""

# 估算 token（中文约 1.5 token/char，英文约 0.25 token/word，取粗略值）
estimate_tokens() {
    local chars=$(wc -c < "$1" | tr -d ' ')
    echo $(( chars * 2 / 3 ))  # 粗略估算
}

echo "--- Token Budget Estimate ---"
total_tokens=0

# SOUL.md
if [ -f "${WORKSPACE:-$HOME/.openclaw/$(basename $(pwd))}/SOUL.md" ]; then
    tokens=$(estimate_tokens "${WORKSPACE:-$HOME/.openclaw/$(basename $(pwd))}/SOUL.md")
    echo "  SOUL.md: ~${tokens} tokens"
    total_tokens=$((total_tokens + tokens))
fi

# TOOLS.md
if [ -f "${WORKSPACE:-$HOME/.openclaw/$(basename $(pwd))}/TOOLS.md" ]; then
    tokens=$(estimate_tokens "${WORKSPACE:-$HOME/.openclaw/$(basename $(pwd))}/TOOLS.md")
    echo "  TOOLS.md: ~${tokens} tokens"
    total_tokens=$((total_tokens + tokens))
fi

# MEMORY.md
if [ -f "$MEMORY_MD" ]; then
    tokens=$(estimate_tokens "$MEMORY_MD")
    echo "  MEMORY.md: ~${tokens} tokens"
    total_tokens=$((total_tokens + tokens))
fi

# memory/ 目录（每个文件摘要估算）
mem_tokens=0
mem_count=0
for f in "$MEMORY_DIR"/*.md; do
    [ -f "$f" ] || continue
    tokens=$(estimate_tokens "$f")
    mem_tokens=$((mem_tokens + tokens))
    mem_count=$((mem_count + 1))
done
echo "  memory/ ($mem_count files): ~${mem_tokens} tokens"
total_tokens=$((total_tokens + mem_tokens))

# AGENTS.md / IDENTITY.md / USER.md
for extra in AGENTS.md IDENTITY.md USER.md HEARTBEAT.md; do
    if [ -f "${WORKSPACE:-$HOME/.openclaw/$(basename $(pwd))}/$extra" ]; then
        tokens=$(estimate_tokens "${WORKSPACE:-$HOME/.openclaw/$(basename $(pwd))}/$extra")
        echo "  $extra: ~${tokens} tokens"
        total_tokens=$((total_tokens + tokens))
    fi
done

echo ""
echo "  TOTAL: ~${total_tokens} tokens"
echo "  Budget: ~12000 tokens (recommended for workspace context)"
echo ""

if [ "$total_tokens" -gt 12000 ]; then
    echo "⚠️  OVER BUDGET by ~$((total_tokens - 12000)) tokens"
    echo ""
    echo "=== Compression Suggestions ==="

    # 找最大的文件
    echo ""
    echo "Top contributors:"
    tmpfile=$(mktemp)
    for f in "$MEMORY_DIR"/*.md "${WORKSPACE:-$HOME/.openclaw/$(basename $(pwd))}"/*.md; do
        [ -f "$f" ] || continue
        tokens=$(estimate_tokens "$f")
        if [ "$tokens" -gt 500 ]; then
            echo "${tokens} $(basename "$f")" >> "$tmpfile"
        fi
    done
    sort -rn "$tmpfile" | head -5 | while read tokens name; do
        echo "  📄 $name — ~${tokens} tokens"
    done
    rm -f "$tmpfile"

    echo ""
    echo "Actions:"
    echo "  1. Archive old memories (>14 days) to memory/archive/"
    echo "  2. Condense top contributors (keep key facts only)"
    echo "  3. Move reference docs out of workspace context"
else
    echo "✅ Within budget ($((12000 - total_tokens)) tokens remaining)"
fi

echo ""
echo "=== Done ==="
