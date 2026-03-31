#!/bin/bash
# caffeinate-guard.sh — 防止 macOS 休眠的守护脚本
# 用法: caffeinate-guard.sh [duration_seconds]  默认 300 (5分钟)
# 在后台运行，SIGKILL 时自动退出

DURATION="${1:-300}"
INTERVAL=240  # 提前60秒重启

cleanup() {
    [ -n "$CAFFEINATE_PID" ] && kill "$CAFFEINATE_PID" 2>/dev/null
    exit 0
}
trap cleanup SIGTERM SIGINT

while true; do
    caffeinate -i -t "$DURATION" &
    CAFFEINATE_PID=$!
    disown
    sleep "$INTERVAL"
done
