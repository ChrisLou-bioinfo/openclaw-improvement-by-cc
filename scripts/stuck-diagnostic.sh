#!/bin/bash
# stuck-diagnostic.sh — 诊断卡住的 exec session 或进程
# shellcheck source=env.sh
[ -f "$(dirname "$0")/env.sh" ] && . "$(dirname "$0")/env.sh"
# 用法: bash stuck-diagnostic.sh [pid]
# 如果不传 pid，自动扫描所有可疑进程

echo "=== Stuck Process Diagnostic ==="
echo "Time: $(date)"
echo ""

if [ -n "$1" ]; then
    # 诊断指定 PID
    PID="$1"
    echo "--- Process $PID ---"
    ps -p "$PID" -o pid=,pcpu=,rss=,etime=,state=,comm= 2>/dev/null || echo "Process not found"
    echo ""
    echo "--- Child Processes ---"
    pgrep -lP "$PID" 2>/dev/null || echo "No children"
    echo ""
    echo "--- Stack Sample (3s) ---"
    sample "$PID" 3 2>/dev/null | head -50 || echo "sample not available"
else
    # 扫描所有可疑进程
    echo "--- All Running Processes (high CPU) ---"
    ps -axo pid=,pcpu=,rss=,etime=,state=,comm= | awk '$2 >= 90 || $5 == "U" || $5 == "D" || $5 == "T" || $5 == "Z"' | head -20
    echo ""
    echo "--- Zombie Processes ---"
    ps -axo pid=,state=,comm= | awk '$2 ~ /Z/' | head -10
    echo ""
    echo "--- High Memory (>1GB RSS) ---"
    ps -axo pid=,rss=,comm= | awk '$2 >= 1048576' | sort -k2 -rn | head -10
    echo ""
    echo "--- OpenClaw/Bun Processes ---"
    ps -axo pid=,pcpu=,rss=,etime=,state=,comm= | grep -iE "openclaw|bun|node" | grep -v grep | head -20
    echo ""
    echo "--- Disk Sleep (state D) ---"
    ps -axo pid=,state=,etime=,comm= | awk '$2 == "D"' | head -10
fi

echo ""
echo "=== Diagnosis Complete ==="
