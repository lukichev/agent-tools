---
name: code-check
description: Review of a change before /qa-test - reads the ticket ACs from the snapshot, checks implementation completeness, scans for debug artifacts and runs one code review, so review fixes land before QA and QA runs once on the final code. Rerun it after any code change: the review then verifies only the delta. Use when the user says "code check", "review before QA", or "check my change before testing".
argument-hint: "<ticket ID, e.g. PROJ-1234>"
disable-model-invocation: true
---

# Code Check

The change is complete against the ACs, free of debug code and reviewed once, before `/qa-test` runs. A review finding changes code, so the review comes first: QA then tests the final code. `/git-publish` runs the gate after QA: QA passed on this code and this review is current.

## Workflow

### 1. Detect the ticket ID

Follow `~/.claude/skills/_shared/ticket-id.md`.

### 2. List the changed files

```bash
sh ~/.claude/skills/ready-check/references/diff.sh --name-only
```

The script lists the files that differ from the merge base in the whole working state: committed, uncommitted and untracked. Work that is not committed yet is part of the change, because `/qa-test` runs before `/git-publish` commits. Never print the full diff here: the reviewer reads it in its own context, and a printed diff stays in this conversation for every later turn.

### 3. Load the ticket

Read `~/.claude/skills/_shared/ticket-snapshot.md` and follow it. The snapshot holds the acceptance criteria, Dev Notes, comments and linked tickets, so no agent run is needed. Fetch an epic, a linked ticket or a Confluence page only when the user asks.

No ticket ID, or no Atlassian MCP and no snapshot: skip the AC rating in step 5 and note it in the summary.

### 4. Debug artifact scan

Read `~/.claude/skills/ready-check/references/debug-artifacts.md` and follow it with `DIFF` = `sh ~/.claude/skills/ready-check/references/diff.sh`. The script prints only the hits, so the diff stays out of this conversation.

### 5. Code review and AC completeness

Launch the `code-reviewer` agent once with the changed files from step 2, so it reads the diff itself. Brief it as `~/.claude/skills/_shared/agent-brief.md` (Reviewer) lays out, with the rating line of `/code-check` and the snapshot path from step 3. On a branch with a prior review record it verifies the prior blockers and reviews only the code changed since, and skips the AC rating. Never relaunch it within this run.

A Ship verdict with no findings is a complete review, not a failed one. Report it as is. Never ask for a deeper pass and never add findings of your own to fill it.

AC gate: all ACs ✅, say so and continue. Any ⚠️ or ❌: flag them and ask the user whether to continue.

### 6. Summary

Print it by `~/.claude/skills/_shared/output-style.md`:

```markdown
## Code Check - PROJ-1234

All 3 passed

| Check | Result | Detail |
| --- | --- | --- |
| AC completeness | passed | 3 of 3 done |
| Debug artifacts | passed | clean |
| Code review | passed | Ship, no findings |

Next: /qa-test
```

A `Fix first` verdict is **FAILED** with the blocker count in Detail, and each blocker follows the table as `file:line` and one line. An AC rated ⚠️ or ❌ is a row of its own, `partial` or **FAILED**, with the missing part in Detail. The last line then reads `Next: Fix the above, then /code-check again`.
