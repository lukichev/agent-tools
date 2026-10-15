#!/usr/bin/env bash
set -euo pipefail

usage() {
  echo "usage: open-session.sh [--dir DIR] [--name NAME] [--prompt TEXT] [--here | --tab | --split] [-- CLAUDE_ARGS...]" >&2
  exit 2
}

toml_escape() {
  local s="$1"
  s="${s//\\/\\\\}"
  s="${s//\"/\\\"}"
  printf '%s' "$s"
}

split_current_pane() {
  osascript - "$1" <<'APPLESCRIPT'
on run argv
  set launchCommand to item 1 of argv
  set restoreClip to true
  try
    set oldClip to the clipboard
  on error
    set restoreClip to false
  end try
  tell application "Warp" to activate
  delay 0.3
  try
    tell application "System Events"
      if (bundle identifier of first process whose frontmost is true) does not start with "dev.warp." then error "Warp is not the frontmost app"
      key code 2 using command down
    end tell
    delay 1.0
    tell application "System Events"
      if (bundle identifier of first process whose frontmost is true) does not start with "dev.warp." then error "Warp lost focus before the paste"
    end tell
    set the clipboard to launchCommand
    tell application "System Events"
      key code 9 using command down
    end tell
    delay 0.5
  on error errMsg number errNum
    if restoreClip then set the clipboard to oldClip
    error errMsg number errNum
  end try
  if restoreClip then set the clipboard to oldClip
end run
APPLESCRIPT
}

press_return() {
  osascript <<'APPLESCRIPT'
tell application "System Events"
  if (bundle identifier of first process whose frontmost is true) does not start with "dev.warp." then error "Warp is not the frontmost app"
  key code 36
end tell
APPLESCRIPT
}

wait_until_removed() {
  local file="$1" tenths="$2" i
  for ((i = 0; i < tenths; i++)); do
    [[ -e "$file" ]] || return 0
    sleep 0.1
  done
  [[ ! -e "$file" ]]
}

run_in_new_pane() {
  local command="$1" marker attempt
  marker="$(mktemp "${TMPDIR:-/tmp}/claude-session-ready.XXXXXX")"
  split_current_pane "rm -f $(printf '%q' "$marker"); $command" || { rm -f "$marker"; return 1; }
  for attempt in 1 2 3 4 5; do
    sleep 1
    press_return || return 2
    wait_until_removed "$marker" 30 && return 0
  done
  return 2
}

dir="$PWD"
name=""
prompt=""
layout=""
claude_args=()

while [[ $# -gt 0 ]]; do
  case "$1" in
    --dir) [[ $# -ge 2 ]] || usage; dir="$2"; shift 2 ;;
    --name) [[ $# -ge 2 ]] || usage; name="$2"; shift 2 ;;
    --prompt) [[ $# -ge 2 ]] || usage; prompt="$2"; shift 2 ;;
    --here|--tab|--split) [[ -z "$layout" ]] || usage; layout="${1#--}"; shift ;;
    --) shift; claude_args=("$@"); break ;;
    *) usage ;;
  esac
done
layout="${layout:-here}"

open -Ra Warp 2>/dev/null || { echo "Warp is not installed" >&2; exit 1; }
[[ -d "$dir" ]] || { echo "not a directory: $dir" >&2; exit 1; }
dir="$(cd "$dir" && pwd)"
title="${name:-claude}"

cmd=(claude)
if [[ -n "$name" ]]; then
  cmd+=(-n "$name")
fi
cmd+=(${claude_args[@]+"${claude_args[@]}"})

launch="$(printf '%q ' "${cmd[@]}")"
launch="${launch% }"
prompt_file=""
if [[ -n "$prompt" ]]; then
  prompt_file="$(mktemp "${TMPDIR:-/tmp}/claude-session-prompt.XXXXXX")"
  printf '%s' "$prompt" > "$prompt_file"
  quoted_prompt_file="$(printf '%q' "$prompt_file")"
  launch+=" \"\$(cat $quoted_prompt_file; rm -f $quoted_prompt_file)\""
fi

if [[ "$layout" == here ]]; then
  status=0
  run_in_new_pane "cd $(printf '%q' "$dir") && $launch" || status=$?
  case "$status" in
    0) echo "Split the current Warp tab: \"$title\" in $dir" ;;
    1)
      [[ -z "$prompt_file" ]] || rm -f "$prompt_file"
      echo "Split failed. Warp needs Automation (System Events) and Accessibility permissions in System Settings > Privacy & Security, and must stay the frontmost app." >&2
      ;;
    *) echo "Split done, but the claude command did not start. It waits in the new pane's input: press Enter there." >&2 ;;
  esac
  exit "$status"
fi

config_dir="$HOME/.warp/tab_configs"
mkdir -p "$config_dir"
stem="claude-session-$(date +%Y%m%d%H%M%S)-$$"
config="$config_dir/$stem.toml"
tab_cmd="rm -f $(printf '%q' "$config"); $launch"

{
  printf 'name = "%s"\ntitle = "%s"\n' "$(toml_escape "$title")" "$(toml_escape "$title")"
  if [[ "$layout" == split ]]; then
    printf '\n[[panes]]\nid = "root"\nsplit = "horizontal"\nchildren = ["shell", "claude"]\n'
    printf '\n[[panes]]\nid = "shell"\ntype = "terminal"\ndirectory = "%s"\n' "$(toml_escape "$dir")"
  fi
  printf '\n[[panes]]\nid = "claude"\ntype = "terminal"\ndirectory = "%s"\ncommands = ["%s"]\n' "$(toml_escape "$dir")" "$(toml_escape "$tab_cmd")"
  if [[ "$layout" == split ]]; then
    printf 'is_focused = true\n'
  fi
} > "$config"

open "warp://tab_config/$stem"
echo "Opened Warp tab \"$title\" in $dir"
