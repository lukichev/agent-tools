#!/bin/sh
pipeline="$1"
[ -n "$pipeline" ] || { echo "usage: jobs.sh <pipeline id> [job name]..."; exit 2; }
shift
out=$(glab api --paginate "projects/:fullpath/pipelines/$pipeline/jobs?per_page=100" 2>&1)
status=$?
if [ $status -ne 0 ]; then
  case "$out" in
    *"(HTTP 4"*) echo "STOP $out"; exit 2 ;;
  esac
  exit 5
fi
printf '%s' "$out" | NAMES="$(printf '%s\n' "$@")" python3 -c '
import json, os, sys
raw = sys.stdin.read()
decoder = json.JSONDecoder(strict=False)
jobs = {}
i = 0
while True:
    while i < len(raw) and raw[i].isspace():
        i += 1
    if i >= len(raw):
        break
    try:
        page, i = decoder.raw_decode(raw, i)
    except ValueError:
        sys.exit(5)
    for j in page:
        if j["name"] not in jobs or j["id"] > jobs[j["name"]]["id"]:
            jobs[j["name"]] = j
names = [n for n in os.environ["NAMES"].split("\n") if n] or sorted(jobs)
for n in names:
    j = jobs.get(n)
    print(n, j["status"] if j else "missing", j["id"] if j else "-")
'
