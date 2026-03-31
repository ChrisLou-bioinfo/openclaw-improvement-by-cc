#!/bin/bash
# worktree-task.sh — Git Worktree 任务隔离
# shellcheck source=env.sh
[ -f "$(dirname "$0")/env.sh" ] && . "$(dirname "$0")/env.sh"
# 为独立任务创建隔离的 git worktree，避免文件冲突
# 用法: bash scripts/worktree-task.sh create <task-name> [branch-from]
#        bash scripts/worktree-task.sh list
#        bash scripts/worktree-task.sh clean <task-name>

WORKSPACE="${WORKSPACE:-$HOME/.openclaw/$(basename $(pwd))}"
ACTION="${1:-list}"
TASK_NAME="${2:-}"

case "$ACTION" in
    create)
        if [ -z "$TASK_NAME" ]; then
            echo "Usage: bash scripts/worktree-task.sh create <task-name> [branch-from]"
            exit 1
        fi
        BASE_BRANCH="${3:-$(git -C "$WORKSPACE" rev-parse --abbrev-ref HEAD 2>/dev/null || echo 'main')}"
        BRANCH="task/$TASK_NAME"
        WORKTREE_PATH="$WORKSPACE/.worktrees/$TASK_NAME"

        if [ -d "$WORKTREE_PATH" ]; then
            echo "❌ Worktree '$TASK_NAME' already exists at $WORKTREE_PATH"
            exit 1
        fi

        if ! git -C "$WORKSPACE" rev-parse --git-dir > /dev/null 2>&1; then
            echo "⚠️  Workspace is not a git repo. Creating isolated directory instead."
            mkdir -p "$WORKTREE_PATH"
            echo "✅ Created: $WORKTREE_PATH"
        else
            git -C "$WORKSPACE" worktree add -b "$BRANCH" "$WORKTREE_PATH" "$BASE_BRANCH" 2>/dev/null
            echo "✅ Worktree created: $TASK_NAME"
            echo "   Path: $WORKTREE_PATH"
            echo "   Branch: $BRANCH (from $BASE_BRANCH)"
        fi
        echo ""
        echo "💡 Run tasks in: $WORKTREE_PATH"
        echo "   Merge back: cd $WORKSPACE && git merge $BRANCH"
        ;;

    list)
        echo "=== Active Worktrees ==="
        if [ -d "$WORKSPACE/.worktrees" ]; then
            for wt in "$WORKSPACE/.worktrees"/*/; do
                [ -d "$wt" ] || continue
                name=$(basename "$wt")
                files=$(find "$wt" -type f 2>/dev/null | wc -l | tr -d ' ')
                size=$(du -sh "$wt" 2>/dev/null | awk '{print $1}')
                echo "  📁 $name — $files files, $size"
            done
        else
            echo "  (none)"
        fi
        # Also check git worktrees
        if git -C "$WORKSPACE" rev-parse --git-dir > /dev/null 2>&1; then
            echo ""
            echo "=== Git Worktrees ==="
            git -C "$WORKSPACE" worktree list 2>/dev/null | tail -n +2 | while read line; do
                echo "  $line"
            done
        fi
        ;;

    clean)
        if [ -z "$TASK_NAME" ]; then
            echo "Usage: bash scripts/worktree-task.sh clean <task-name>"
            exit 1
        fi
        WORKTREE_PATH="$WORKSPACE/.worktrees/$TASK_NAME"
        BRANCH="task/$TASK_NAME"

        if [ -d "$WORKTREE_PATH" ]; then
            rm -rf "$WORKTREE_PATH"
            echo "✅ Removed: $WORKTREE_PATH"
        fi
        git -C "$WORKSPACE" worktree remove "$WORKTREE_PATH" 2>/dev/null
        git -C "$WORKSPACE" branch -D "$BRANCH" 2>/dev/null
        echo "✅ Cleaned up: $TASK_NAME"
        ;;

    *)
        echo "Usage: bash scripts/worktree-task.sh {create|list|clean} [args]"
        echo ""
        echo "  create <name> [branch]  — Create isolated worktree"
        echo "  list                    — List active worktrees"
        echo "  clean <name>            — Remove worktree and branch"
        ;;
esac
