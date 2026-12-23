#!/bin/sh
ticket="${1:--}"
[ $# -gt 0 ] && shift
checks="${*:-qa review debug}"
base_branch="${GATE_BASE:-main}"
root=$(git rev-parse --show-toplevel 2>/dev/null) || { echo "FAIL gate - not a git repository"; exit 1; }
cd "$root" || exit 1
fails=0
asks=0

fail() { printf 'FAIL %s\n' "$1"; fails=$((fails + 1)); }
ask() { printf 'ASK %s\n' "$1"; asks=$((asks + 1)); }
pass() { printf 'PASS %s\n' "$1"; }
info() { printf 'INFO %s\n' "$1"; }
wants() { case " $checks " in *" $1 "*) return 0 ;; *) return 1 ;; esac; }

snap() {
  idx=$(mktemp)
  cp "$(git rev-parse --git-dir)/index" "$idx"
  GIT_INDEX_FILE="$idx" git add -A -- . ':(exclude,glob)**/.claude/agent-memory/**' >/dev/null 2>&1
  GIT_INDEX_FILE="$idx" git write-tree
  rm -f "$idx"
}

rating_scan() {
  awk '
    function flush() {
      if (pending) {
        if (accepted) ok++
        else print "ASK\t" ptext
        pending = 0
      }
    }
    /^## / {
      flush()
      insec = ($0 == "## Acceptance Criteria" || $0 == "## Additional Testing" || $0 == "## Automated Tests")
      infence = 0
      next
    }
    !insec { next }
    /^ *```/ { infence = !infence; next }
    infence { next }
    /^ *- / {
      match($0, /^ */)
      indent = RLENGTH
      body = $0
      sub(/^ *- /, "", body)
      if (pending && indent <= pindent) flush()
      if (index(body, "❌") == 1) print "FAIL\t" body
      else if (index(body, "❓") == 1) { pending = 1; accepted = 0; pindent = indent; ptext = body }
      else if (pending && body ~ /^ℹ/ && index(body, "Accepted:")) accepted = 1
    }
    END { flush(); print "OK\t" ok + 0 }
  ' "$1"
}

qa_check() {
  report=".claude/scratch/$ticket/qa/report.md"
  if [ "$ticket" = "-" ]; then
    info "qa - no ticket, skipped"
    return
  fi
  if [ ! -f "$report" ]; then
    ask "qa-report - no QA report at $report: /qa-test has not run"
    return
  fi

  scan=$(rating_scan "$report")
  failed=$(printf '%s\n' "$scan" | grep -c '^FAIL')
  unaccepted=$(printf '%s\n' "$scan" | grep -c '^ASK')
  accepted=$(printf '%s\n' "$scan" | sed -n 's/^OK	//p')
  if [ "$failed" -gt 0 ]; then
    fail "qa-lines - $failed line(s) rated ❌"
    printf '%s\n' "$scan" | sed -n 's/^FAIL	/  /p'
  fi
  if [ "$unaccepted" -gt 0 ]; then
    ask "qa-lines - $unaccepted line(s) rated ❓ with no accepted note"
    printf '%s\n' "$scan" | sed -n 's/^ASK	/  /p'
  fi
  if [ "$failed" -eq 0 ] && [ "$unaccepted" -eq 0 ]; then
    pass "qa-lines - no ❌, no open ❓ ($accepted accepted)"
  fi

  command_line=$(awk '/^## Fingerprint/ { f = 1 } f && /^\$ / { sub(/^\$ /, ""); print; exit }' "$report")
  fp_script="$HOME/.claude/skills/qa-test/references/fingerprint.sh"
  case "$command_line" in
    "sh ~/.claude/skills/qa-test/references/fingerprint.sh "*)
      args=${command_line#sh ~/.claude/skills/qa-test/references/fingerprint.sh }
      fp_base=${args%% *}
      rest=${args#"$fp_base"}
      rest=${rest# }
      excludes=${rest#\'}
      excludes=${excludes%\'}
      recorded=$(mktemp)
      current=$(mktemp)
      awk '/^## Fingerprint/ { f = 1; next } f && /^\$ / { c = 1; next } f && c && /^```/ { exit } f && c { print }' "$report" | sort > "$recorded"
      sh "$fp_script" "$fp_base" "$excludes" | sort > "$current"
      changed=$(diff "$recorded" "$current" | sed -n 's/^[<>] [^	]*	//p' | sort -u)
      rm -f "$recorded" "$current"
      if [ -n "$changed" ]; then
        fail "qa-fresh - $(printf '%s\n' "$changed" | wc -l | tr -d ' ') file(s) changed since QA: run /qa-test"
        printf '%s\n' "$changed" | sed 's/^/  /'
      else
        pass "qa-fresh - the code matches the QA fingerprint"
      fi
      ;;
    *) fail "qa-fresh - the report has no recognisable fingerprint command: treat QA as stale" ;;
  esac

  posted=$(sed -n 's/^| Posted | \(.*\) |$/\1/p' "$report")
  sub_task=$(sed -n 's/^| QA sub-task | \(.*\) |$/\1/p' "$report")
  if [ "$posted" = "no" ] && [ -n "$sub_task" ] && [ "$sub_task" != "none" ]; then
    info "qa-posted - not posted to $sub_task yet: /qa-post"
  fi
}

review_check() {
  branch=$(git rev-parse --abbrev-ref HEAD)
  if [ "$branch" = "HEAD" ]; then
    ask "review - detached HEAD, no review record"
    return
  fi
  key=$(printf '%s' "$branch" | tr '/' '-')
  record="$(git rev-parse --git-common-dir)/code-review/$key.md"
  if [ ! -f "$record" ]; then
    ask "review - no code review on this branch: /code-check has not run"
    return
  fi
  reviewed=$(sed -n 's/^snapshot: //p' "$record" | head -1)
  verdict=$(sed -n 's/^verdict: //p' "$record" | head -1)
  now=$(snap)
  if [ "$reviewed" != "$now" ]; then
    fail "review - the code changed since the last review: /code-check verifies the delta"
  elif [ "$verdict" != "Ship" ]; then
    fail "review - the last verdict is $verdict: fix the blockers, then run /code-check"
  else
    pass "review - Ship on the current code"
  fi
}

debug_check() {
  git merge-base "$base_branch" HEAD >/dev/null 2>&1 || { ask "debug - no merge base with $base_branch"; return; }
  hits=$(sh "$HOME/.claude/skills/ready-check/references/diff.sh" | sh "$HOME/.claude/skills/ready-check/references/debug-scan.sh")
  if [ -n "$hits" ]; then
    ask "debug - $(printf '%s\n' "$hits" | wc -l | tr -d ' ') added line(s) look like debug code"
    printf '%s\n' "$hits" | head -20 | sed 's/^/  /'
  else
    pass "debug - no debug artifacts added"
  fi
}

wants qa && qa_check
wants review && review_check
wants debug && debug_check

[ "$fails" -gt 0 ] && exit 1
[ "$asks" -gt 0 ] && exit 2
exit 0
