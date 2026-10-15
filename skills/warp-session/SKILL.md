---
name: warp-session
description: Open a new Claude Code session in Warp, as a split pane beside the current one or in a new tab, in the current project or another directory, with an optional session name, starting prompt, git worktree or other claude flags. Use when the user asks to open, start, spawn or launch another Claude session, a parallel session, a split or pane running claude, a new terminal or tab running claude, or to hand a task off to a separate session. macOS and Warp only.
argument-hint: "<task for the new session (optional)>"
allowed-tools: Bash
---

# Warp Session

Each run starts one independent Claude session in Warp. This session cannot read or steer it after launch.

Request: $ARGUMENTS
Branch: !`git branch --show-current 2>/dev/null || echo "(not a git repo)"`

## Layouts

| Flag | Result | Mechanism |
|------|--------|-----------|
| none or `--here` | Splits the current Warp tab, claude in the new right pane | Presses ⌘D, pastes the launch command, presses Enter until the command starts |
| `--tab` | New tab after the current one | Warp tab config |
| `--split` | New tab, plain shell on the left, claude on the right | Warp tab config |

The default split needs Warp turned on under System Settings → Privacy & Security → Automation (System Events) and → Accessibility. Warp must stay the frontmost app for about five seconds, so tell the user not to type or switch apps while it runs. It puts the launch command on the clipboard for a moment, then restores the previous clipboard text.

The script exits 1 when the split fails: give the user the two permission settings and stop. It exits 2 when the command reached the new pane but never started: tell the user to press Enter in that pane.

## Steps

1. Open only the sessions the user asked for, one script run per session.
2. Use the default split unless the user asks for a new tab (`--tab`) or a new tab with a shell beside claude (`--split`).
3. Pick the directory: the one the user named, else `git rev-parse --show-toplevel`, else `pwd`.
4. Name the session with steps 1 and 2 of `~/.claude/skills/session-name/SKILL.md`, from the task the new session gets, not from this session's task. Skip `--name` when the new session has no task.
5. Write the prompt when the user hands the new session a task. The new session sees none of this conversation, so the prompt carries the ticket, the files, the decisions made and the expected outcome. Skip `--prompt` to open a plain `claude`.
6. Add claude flags after `--` only on request, for example `-w <name>` for a worktree, `--model <model>`, `--permission-mode <mode>`.
7. Run, with the prompt in a quoted heredoc so the shell leaves it untouched:
   ```bash
   ~/.claude/skills/warp-session/scripts/open-session.sh \
     [--tab | --split] \
     --dir '<dir>' \
     --name '<name>' \
     --prompt "$(cat <<'EOF'
   <prompt>
   EOF
   )" \
     -- <claude flags>
   ```
8. Report one line per session: the name, the directory and the layout.

The new session deletes its prompt file and, for a tab, its tab config when it starts. If a tab never opens, a `claude-session-*.toml` stays in `~/.warp/tab_configs/` and shows in Warp's `+` menu; delete it.

**Example**
User in `~/code/api` on branch `DOC-1234-retry`: "open a session to write the missing specs for the retry service"
```bash
~/.claude/skills/warp-session/scripts/open-session.sh \
  --dir ~/code/api \
  --name '[DOC-1234] Retry service specs' \
  --prompt "$(cat <<'EOF'
Write unit specs for src/retry/retry.service.ts on branch DOC-1234-retry. Cover the backoff cap and the give-up path. Follow the test conventions in CLAUDE.md. Do not commit.
EOF
)"
```
