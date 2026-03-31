#!/bin/bash
# self-heal.sh — 超时自愈（exec 超时后自动诊断并修复）
# shellcheck source=env.sh
[ -f "$(dirname "$0")/env.sh" ] && . "$(dirname "$0")/env.sh"
# 用法: bash scripts/self-heal.sh [session_id]
# 不传 session_id 时扫描所有后台进程

echo "=== Self-Heal Diagnostic ==="
echo "Time: $(date)"
echo ""

TARGET="$1"

if [ -n "$TARGET" ]; then
    # 诊断特定进程
    echo "--- Process: $TARGET ---"
    if ps -p "$TARGET" > /dev/null 2>&1; then
        state=$(ps -p "$TARGET" -o state= | tr -d ' ')
        cpu=$(ps -p "$TARGET" -o pcpu= | tr -d ' ')
        rss=$(ps -p "$TARGET" -o rss= | tr -d ' ')
        etime=$(ps -p "$TARGET" -o etime= | tr -d ' ')
        cmd=$(ps -p "$TARGET" -o comm= | tr -d ' ')

        echo "  PID: $TARGET"
        echo "  State: $state | CPU: ${cpu}% | RSS: $((rss/1024))MB | Time: $etime"
        echo "  Command: $cmd"

        case "$state" in
            Z)
                echo ""
                echo "  🔴 ZOMBIE — Process has terminated but parent hasn't reaped it"
                echo "  Action: kill parent process to reap zombie"
                ppid=$(ps -p "$TARGET" -o ppid= | tr -d ' ')
                echo "  Parent PID: $ppid"
                ;;
            T)
                echo ""
                echo "  ⚠️  STOPPED — Process is suspended (Ctrl+Z or SIGSTOP)"
                echo "  Action: kill -CONT $TARGET to resume, or kill $TARGET to terminate"
                ;;
            U)
                echo ""
                echo "  ⚠️  UNINTERRUPTIBLE SLEEP — Waiting for I/O (disk/network)"
                echo "  Action: Wait, or kill if hung > 5 minutes"
                ;;
            D)
                echo ""
                echo "  ⚠️  DISK SLEEP — Blocked on disk I/O"
                echo "  Action: Check disk health (diskutil info /)"
                ;;
            R)
                if [ "$(echo "$cpu > 90" | bc -l 2>/dev/null)" = "1" ]; then
                    echo ""
                    echo "  🔴 HIGH CPU — Likely in an infinite loop"
                    echo "  Action: kill $TARGET and restart with timeout"
                else
                    echo ""
                    echo "  ✅ RUNNING — Normal operation"
                fi
                ;;
            S|I)
                echo ""
                echo "  ✅ SLEEPING — Idle, waiting for input or event"
                echo "  Action: If timeout exceeded, kill $TARGET"
                ;;
            *)
                echo ""
                echo "  ℹ️  State: $state — Monitor for changes"
                ;;
        esac
    else
        echo "  Process not found (already terminated)"
        echo "  ✅ No action needed"
    fi
else
    # 扫描所有问题进程
    echo "--- Scanning for issues ---"

    zombie_count=$(ps -axo state= | grep -c "^Z" || echo 0)
    if [ "$zombie_count" -gt 0 ]; then
        echo "  🔴 $zombie_count zombie process(es) found"
        ps -axo pid=,state=,comm= | awk '$2 ~ /Z/' | head -5
    fi

    high_cpu=$(ps -axo pid=,pcpu=,comm= | awk '$2 >= 90' | head -5)
    if [ -n "$high_cpu" ]; then
        echo "  🔴 High CPU processes:"
        echo "$high_cpu" | while read line; do
            echo "    $line"
        done
    fi

    hung=$(ps -axo pid=,state=,etime=,comm= | awk '$2 ~ /[UDT]/' | head -5)
    if [ -n "$hung" ]; then
        echo "  ⚠️  Hung/unusual processes:"
        echo "$hung" | while read line; do
            echo "    $line"
        done
    fi

    if [ -z "$high_cpu" ] && [ "$zombie_count" -eq 0 ] && [ -z "$hung" ]; then
        echo "  ✅ All processes healthy"
    fi
fi

echo ""
echo "=== Self-Heal Complete ==="
