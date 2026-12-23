#!/bin/sh
root=$(git rev-parse --show-toplevel) || exit 1
cd "$root" || exit 1
base=$(git merge-base "${GATE_BASE:-main}" HEAD) || exit 1
idx=$(mktemp)
cp "$(git rev-parse --git-dir)/index" "$idx"
GIT_INDEX_FILE="$idx" git add -A -- . ':(exclude,glob)**/.claude/agent-memory/**' >/dev/null 2>&1
tree=$(GIT_INDEX_FILE="$idx" git write-tree)
rm -f "$idx"
git diff "$@" "$base" "$tree"
