#!/bin/bash
# agent-progress.sh — 子 agent 进度报告
# shellcheck source=env.sh
[ -f "$(dirname "$0")/env.sh" ] && . "$(dirname "$0")/env.sh"
# 检查所有活跃的 sessions/subagents，生成进度摘要
# 用法: bash scripts/agent-progress.sh

echo "=== Agent Progress Report ==="
echo "Time: $(date)"
echo ""

# 检查后台进程
echo "--- Background Exec Sessions ---"
exec_count=$(ps aux | grep -c "[e]xec\|[s]essions_spawn" || echo 0)
echo "  Active exec-related processes: $exec_count"

# 检查 bun/node 后台进程
echo ""
echo "--- Runtime Processes ---"
ps aux | grep -E "[b]un|[n]ode.*openclaw" | awk '{
    cpu=$3; rss=$6;
    pid=$2;
    cmd=$11;
    for(i=12;i<=NF;i++) cmd=cmd" "$i;
    if(rss > 10000) {
        printf "  PID %s: %.1f%% CPU, %.0fMB RSS — %s\n", pid, cpu, rss/1024, substr(cmd,1,60)
    }
}' | head -10

# 检查 /tmp 下的临时文件
echo ""
echo "--- Temp Files ---"
tmp_count=$(find /tmp/openclaw -type f 2>/dev/null | wc -l | tr -d ' ')
tmp_size=$(du -sh /tmp/openclaw 2>/dev/null | awk '{print $1}')
echo "  /tmp/openclaw: $tmp_count files, $tmp_size"

echo ""
echo "=== Report Complete ==="
