#!/bin/sh
[ $# -ge 5 ] || { echo "usage: api.sh <env file> <key variable> <auth scheme> <METHOD> <URL> [json body]" >&2; exit 2; }
case "$2" in ''|*[!A-Z0-9_]*) echo "bad key variable: $2" >&2; exit 2 ;; esac
set -a
. "$1" || exit 1
set +a
eval "key=\${$2:-}"
[ -n "$key" ] || { echo "$2 is not set in $1" >&2; exit 1; }
scheme=$3 method=$4 url=$5
shift 5
if [ $# -gt 0 ]; then
  curl -sS -X "$method" "$url" -H "Authorization: $scheme $key" -H 'Content-Type: application/json' --data "$1" -w '\nHTTP %{http_code}\n'
else
  curl -sS -X "$method" "$url" -H "Authorization: $scheme $key" -w '\nHTTP %{http_code}\n'
fi
