#!/bin/sh
cd "$(git rev-parse --show-toplevel)" || exit 1
idx=$(mktemp)
cp "$(git rev-parse --git-dir)/index" "$idx"
GIT_INDEX_FILE="$idx" git add -A -- . ':(exclude,glob)**/.claude/agent-memory/**' >/dev/null 2>&1
GIT_INDEX_FILE="$idx" git write-tree
rm -f "$idx"
