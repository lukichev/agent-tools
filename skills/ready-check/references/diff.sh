#!/bin/sh
root=$(git rev-parse --show-toplevel) || exit 1
cd "$root" || exit 1
base=$(git merge-base "${GATE_BASE:-main}" HEAD) || exit 1
tree=$(sh "$(dirname "$0")/snap.sh") || exit 1
git diff "$@" "$base" "$tree"
