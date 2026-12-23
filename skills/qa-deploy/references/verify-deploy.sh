#!/bin/sh
job="$1"
tag="$2"
[ -n "$job" ] && [ $# -ge 2 ] || { echo "usage: verify-deploy.sh <job id> <image tag or -> [marker]..." >&2; exit 2; }
shift 2

status=$(glab api "projects/:fullpath/jobs/$job" 2>&1 | python3 -c 'import json, sys
try:
    print(json.load(sys.stdin)["status"])
except Exception:
    print("unreadable")')
trace=$(glab api "projects/:fullpath/jobs/$job/trace" 2>&1 | perl -pe 's/\e\[[0-9;]*[mK]//g; s/\r/\n/g; s/^\S+Z \d\d[O+E]\+? ?//')
[ -n "$trace" ] || { echo "FAIL trace - empty or unreadable trace for job $job"; exit 1; }

bad=0
if [ "$status" = "success" ]; then
  echo "PASS status - job $job is success"
else
  echo "FAIL status - job $job is $status"
  bad=1
fi

if [ "$tag" != "-" ]; then
  line=$(printf '%s\n' "$trace" | grep -F -- "$tag" | head -1)
  if [ -n "$line" ]; then
    echo "PASS tag - $tag"
    echo "  $line"
  else
    echo "FAIL tag - $tag is not in the trace"
    bad=1
  fi
fi

for marker in "$@"; do
  line=$(printf '%s\n' "$trace" | grep -F -- "$marker" | head -1)
  if [ -n "$line" ]; then
    echo "PASS marker - $marker"
    echo "  $line"
  else
    echo "FAIL marker - $marker"
    bad=1
  fi
done

if [ $bad -ne 0 ]; then
  echo "TAIL"
  printf '%s\n' "$trace" | tail -15 | sed 's/token=[^ ]*/token=REDACTED/; s/^/  /'
fi
exit $bad
