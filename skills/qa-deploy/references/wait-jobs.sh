#!/bin/sh
pipeline="$1"
[ -n "$pipeline" ] && [ $# -gt 1 ] || { echo "usage: wait-jobs.sh <pipeline id> <job name>..."; exit 2; }
here=$(dirname "$0")
deadline=$(( $(date +%s) + ${WAIT_JOBS_TIMEOUT:-5400} ))
last=""
while :; do
  state=$(sh "$here/jobs.sh" "$@")
  code=$?
  [ $code -eq 2 ] && { echo "$state"; exit 2; }
  if [ $code -eq 0 ] && [ -n "$state" ]; then
    if [ "$state" != "$last" ]; then
      printf '%s\n' "$state" | sed "s/^/$(date -u +%H:%M:%S) /"
      last="$state"
    fi
    if ! printf '%s\n' "$state" | grep -qE ' (created|pending|running|preparing|waiting_for_resource|scheduled) '; then
      printf '%s\n' "$state" | grep -qE ' (failed|canceled|skipped|missing) ' && exit 1
      printf '%s\n' "$state" | grep -q ' manual ' && exit 4
      exit 0
    fi
  fi
  [ "$(date +%s)" -gt "$deadline" ] && { echo "STOP timed out"; exit 3; }
  sleep "${WAIT_JOBS_INTERVAL:-30}"
done
