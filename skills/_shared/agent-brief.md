# Agent Brief

One layout for what a skill hands to a nested session or to the `code-reviewer`, so the same inputs start the same run. The skill fills the blanks and adds nothing outside them. A blank with nothing to say reads `none`.

## Rules

- Name a file by path. The run reads it; the brief never carries its content.
- A message to a running session carries the text itself, never an `@` reference.
- Every brief says what the run does when blocked. A nested session is a real session and asks the user. A subagent cannot talk to the user: it names the blocker in its report and stops.

## Nested session

Started through `mcp__ccd_session__start_session` by `/qa-test` and `/qa-deploy`. Fixed parameters: `initiation: "user_asked"`, `context: "fresh"`, `use_worktree: false`. The skill supplies `title`, `model` and `effort`.

| Skill | ROLE | SKILL | N | TITLE | REPORT | Default model, effort |
| --- | --- | --- | --- | --- | --- | --- |
| `/qa-test` | QA | `~/.claude/skills/qa-test/SKILL.md` | 11 | `[<TICKET>] QA test` | `DIR/report.md` | `claude-sonnet-5-5`, `medium` |
| `/qa-deploy` | deploy | `~/.claude/skills/qa-deploy/SKILL.md` | 10 | `[<TICKET>] QA deploy` | `DIR/deploy.md` | `claude-sonnet-5-5`, `low` |

### Start or reuse

The calling session only starts or reuses the nested session. The skill's own Claude desktop app section says when this applies and what the skill adds.

1. Detect the ticket ID by `~/.claude/skills/_shared/ticket-id.md`. Run no workflow step of the skill here.
2. Note the time (`date +%s`). Then look for the ticket's session before starting one. Call `mcp__ccd_session_mgmt__list_sessions` with `include_archived: true` and `limit: 100`, not `linked`: a rerun often comes from a different session than the one that started it. The match is the exact TITLE; the list is newest first, so take the first match. Then:
   - **No match:** go to step 3.
   - **Match with `state` `working` or `needs_input`:** the session is mid-run or waiting for the user. Send nothing and start nothing. Link it, say which, and end the turn.
   - **Match, archived:** `mcp__ccd_session_mgmt__unarchive_session` first, then step 4.
   - **Match, any other state:** step 4.
3. Start the session with `title` = TITLE, the `prompt` and `background` below, and `model` and `effort` from the project's section for the skill, else the defaults in the table. Go to step 5.
4. Reuse the session. Call `SendMessage` with `to` the match's `local_…` session id and `notify_when_idle: true`. The message starts with "New <ROLE> run for `<TICKET>`." and says: you are the <ROLE> session; re-read SKILL and run its workflow from step 1; never start another session; done is the step N summary. It then lists what changed since the last run and what the skill's section adds. Delivery `unconfirmed`: do not send again.
5. Link the session and end the turn. Every question and approval of the workflow happens there. Never poll it.
6. When its note or idle notice arrives, read REPORT. It counts only when its modification time (`stat -f %m`) is later than the time from step 2. A missing or older report means the session is still working or waiting for the user: say so and end the turn, and relay nothing from an older report. Otherwise relay the step N summary from the report, not from the note.

`start_session` refused or the message not delivered: say why and ask whether to run the workflow here. Never fall back silently.

### Brief

`prompt`:

```text
You are the <ROLE> session for <TICKET>. Read <SKILL> and run its workflow from step 1 in this session, with references/ resolved against that folder. Never start another session. Done is the step <N> summary.
```

`background`:

```text
Ticket: <TICKET>
Branch: <branch>
Change: <one sentence: what the change does>
Touches: <services or areas the change reaches>
Context: <what the run needs from this conversation, or none>
```

`Context` carries what only this conversation knows. For `/qa-test` that is the inputs of the test plan: agreed behaviour, known gaps and earlier rounds.

## Reviewer

Launched through the Agent tool with `subagent_type: "code-reviewer"` by `/code-check` and `/git-publish`. The agent reads `CLAUDE.md` itself and decides from its review record whether the run is a full review or a verification of prior blockers, so the brief names neither.

```text
Review the changeset on the current branch.
Files: <output of sh ~/.claude/skills/ready-check/references/diff.sh --name-only>
AC rating: <rating line, or skip>
You cannot talk to the user. When something blocks the review, say what in your report and stop.
```

The rating line of `/code-check`:

```text
On a full review, rate every acceptance criterion in <snapshot path> by ~/.claude/skills/ready-check/references/ac-coverage.md (TICKET = that path, DIFF = the diff you review, TREE = <repo root>) and append the result as an ## AC Coverage section that never changes the verdict. A verification run skips it.
```

`/git-publish` sends `AC rating: skip`. `/mr-review` writes its own reviewer prompt per merge request (worktree path, base sha, open discussions) and does not use this layout.
