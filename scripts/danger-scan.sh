#!/bin/bash
# danger-scan.sh — 危险操作扫描（YOLO Classifier 简化版）
# shellcheck source=env.sh
[ -f "$(dirname "$0")/env.sh" ] && . "$(dirname "$0")/env.sh"
# 用法: bash scripts/danger-scan.sh "command_to_check"

CMD="$1"

if [ -z "$CMD" ]; then
    echo "Usage: bash scripts/danger-scan.sh \"command\""
    exit 0
fi

RISK=0
WARNINGS=()

# Helper: check if command matches a regex
match() { echo "$CMD" | grep -qiE "$1"; }

# 解释器执行任意代码
match "python[23]? -c|python[23]? -m |node -e|node --eval|perl -e|ruby -e|deno (eval|run)" && {
    WARNINGS+=("⚠️  Code execution via interpreter")
    RISK=$((RISK + 1))
}

# 管道到 shell
match '\|.*(/bin/(ba)?sh|zsh|fish|bash)' && {
    WARNINGS+=("⚠️  Piped into shell")
    RISK=$((RISK + 2))
}

# 远程脚本执行
match '(curl|wget).*\|.*(ba)?sh' && {
    WARNINGS+=("🔴 Remote script execution")
    RISK=$((RISK + 3))
}

# 危险删除
match 'rm -(rf|r) /|rm -(rf|r) ~|rm -(rf|r) \.\.' && {
    WARNINGS+=("🔴 Destructive deletion")
    RISK=$((RISK + 5))
}

# sudo + 危险
match 'sudo.*(rm|mv|chmod 777|chown)' && {
    WARNINGS+=("🔴 Privilege escalation + destructive")
    RISK=$((RISK + 4))
}

# git force push
match 'git push.*--force|git push.*-f' && {
    WARNINGS+=("⚠️  Force push")
    RISK=$((RISK + 2))
}

# 网络外传
match '(scp|rsync).*@|curl.*-d.*@|nc (-l|-e)' && {
    WARNINGS+=("⚠️  Data transfer")
    RISK=$((RISK + 2))
}

# 过宽权限
match 'chmod( -R)? 777' && {
    WARNINGS+=("⚠️  Overly permissive permissions")
    RISK=$((RISK + 1))
}

# 环境变量注入
match 'export.*(PATH|LD_|DYLD_INSERT)' && {
    WARNINGS+=("⚠️  Environment variable manipulation")
    RISK=$((RISK + 2))
}

# docker 危险
match 'docker (rm|rmi).*(-a|--all)|docker system prune' && {
    WARNINGS+=("⚠️  Bulk container/image removal")
    RISK=$((RISK + 2))
}

# --- Report ---
if [ "$RISK" -eq 0 ]; then
    echo "✅ Safe — no dangerous patterns"
else
    echo "🔴 Risk: $RISK/10 | Command: $CMD"
    for w in "${WARNINGS[@]}"; do echo "  $w"; done
    echo ""
    [ "$RISK" -ge 5 ] && echo "🚫 Do not execute without explicit approval"
    [ "$RISK" -ge 3 ] && [ "$RISK" -lt 5 ] && echo "⚠️  Review before executing"
    [ "$RISK" -lt 3 ] && echo "💡 Low risk, verify source"
fi
