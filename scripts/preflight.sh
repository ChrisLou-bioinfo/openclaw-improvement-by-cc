#!/bin/bash
# preflight.sh — 任务启动前预检
# shellcheck source=env.sh
[ -f "$(dirname "$0")/env.sh" ] && . "$(dirname "$0")/env.sh"
# 在每次新任务开始前运行，确保环境健康
# 用法: bash scripts/preflight.sh

echo "🔍 Preflight Check"
echo "=================="
echo ""

PASS=0
WARN=0
FAIL=0

# 1. 磁盘空间
echo "[1/8] Disk Space..."
disk_pct=$(df / | awk 'NR==2 {print $5}' | tr -d '%')
if [ "$disk_pct" -gt 90 ]; then
    echo "  ❌ FAIL: Disk ${disk_pct}% full"
    FAIL=$((FAIL + 1))
elif [ "$disk_pct" -gt 80 ]; then
    echo "  ⚠️  WARN: Disk ${disk_pct}% full"
    WARN=$((WARN + 1))
else
    echo "  ✅ Disk ${disk_pct}%"
    PASS=$((PASS + 1))
fi

# 2. 内存
echo "[2/8] Memory..."
mem_avail=$(vm_stat | awk '/Pages free/ {free=$3} /Pages active/ {active=$3} /Pages inactive/ {inactive=$3} /Pages speculative/ {spec=$3} END {print (free+active+inactive+spec)*4096}' 2>/dev/null)
if [ -n "$mem_avail" ] && [ "$mem_avail" -lt 1000000000 ]; then
    echo "  ⚠️  WARN: Low memory available ($((mem_avail/1024/1024))MB)"
    WARN=$((WARN + 1))
else
    echo "  ✅ Memory OK"
    PASS=$((PASS + 1))
fi

# 3. 网络
echo "[3/8] Network..."
if curl -s --connect-timeout 5 -o /dev/null -w "" https://open.bigmodel.cn 2>/dev/null; then
    echo "  ✅ GLM API reachable"
    PASS=$((PASS + 1))
else
    echo "  ❌ FAIL: GLM API unreachable"
    FAIL=$((FAIL + 1))
fi

# 4. 代理（可选，如果配置了 SOCKS5 代理）
echo "[4/8] Proxy..."
PROXY_PORT="${PROXY_PORT:-1080}"
if nc -z 127.0.0.1 "$PROXY_PORT" 2>/dev/null; then
    echo "  ✅ SOCKS5 proxy on :$PROXY_PORT"
    PASS=$((PASS + 1))
else
    echo "  ℹ️  No SOCKS5 proxy (optional)"
fi

# 5. OpenClaw Gateway
echo "[5/8] OpenClaw Gateway..."
if pgrep -f "openclaw-gateway" > /dev/null 2>&1; then
    echo "  ✅ Gateway running"
    PASS=$((PASS + 1))
else
    echo "  ❌ FAIL: Gateway not running"
    FAIL=$((FAIL + 1))
fi

# 6. /tmp 清理
echo "[6/8] Temp Files..."
tmp_size=$(du -sk /tmp/openclaw 2>/dev/null | awk '{print $1}')
if [ "$tmp_size" -gt 102400 ]; then
    echo "  ⚠️  WARN: /tmp/openclaw is $((tmp_size/1024))MB (consider cleaning)"
    WARN=$((WARN + 1))
else
    echo "  ✅ /tmp/openclaw is $((tmp_size/1024))MB"
    PASS=$((PASS + 1))
fi

# 7. Workspace 状态
echo "[7/8] Workspace..."
ws_files=$(find $WORKSPACE -maxdepth 1 -name "*.md" | wc -l | tr -d ' ')
echo "  ✅ $ws_files config files in workspace"
PASS=$((PASS + 1))

# 8. Git 状态
echo "[8/8] Git..."
if git -C $WORKSPACE status --porcelain 2>/dev/null | head -1; then
    changes=$(git -C $WORKSPACE status --porcelain 2>/dev/null | wc -l | tr -d ' ')
    echo "  ℹ️  $changes uncommitted changes"
else
    echo "  ℹ️  Not a git repo (optional)"
fi

# Summary
echo ""
echo "=================="
echo "✅ $PASS passed | ⚠️  $WARN warnings | ❌ $FAIL failures"
if [ "$FAIL" -gt 0 ]; then
    echo "🚫 Fix failures before starting tasks"
elif [ "$WARN" -gt 0 ]; then
    echo "⚠️  Warnings noted, proceed with caution"
else
    echo "🚀 All clear — ready to go"
fi
