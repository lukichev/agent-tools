#!/bin/sh
cd "$(git rev-parse --show-toplevel)" || exit 1
base=$(git merge-base "${1:-main}" HEAD) || exit 1
exclude='\.spec\.|\.test\.|_test\.(go|dart)$|(^|/)test_[^/]*\.py$|\.md$|(^|/)__tests__/|(^|/)\.claude/'
[ -n "$2" ] && exclude="$exclude|$2"
{ git diff --name-only "$base"; git ls-files --others --exclude-standard; } \
  | sort -u \
  | grep -Ev "$exclude" \
  | while IFS= read -r f; do
      if [ -f "$f" ]; then
        printf '%s\t%s\n' "$(git hash-object "$f")" "$f"
      else
        printf 'deleted\t%s\n' "$f"
      fi
    done
