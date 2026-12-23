---
name: git-publish
description: End-to-end publish flow. Commit, push, create a GitLab MR and post it to Slack #dev-merge-requests in one command. Orchestrates /git-commit, /git-push, and /mr-create.
argument-hint: "<commit type (optional)>"
disable-model-invocation: true
---

# Git Publish

Run the full publish flow: commit, push, create merge request, post it to Slack.

Before each step, read the skill file and follow it. Each file holds rules that this one does not repeat:
- `/git-commit` → `~/.claude/skills/git-commit/SKILL.md`
- `/git-push` → `~/.claude/skills/git-push/SKILL.md`
- `/mr-create` → `~/.claude/skills/mr-create/SKILL.md`

Read `~/.claude/guides/glab-api.md` before you call `glab`.

## Workflow

### 1. Gate

```bash
sh ~/.claude/skills/git-publish/references/gate.sh <TICKET>
```

`<TICKET>` is the ticket ID in the branch name, or `-` when there is none. The script is deterministic: it checks the `/qa-test` report (no ❌, every ❓ accepted, the fingerprint still matches the code), that the code review is current for this tree, and that the diff adds no debug code. It costs no model turns.

- A `FAIL review` line that says the code changed since the last review: launch the `code-reviewer` agent once, briefed as `~/.claude/skills/_shared/agent-brief.md` (Reviewer) lays out, with `AC rating: skip`. It verifies the prior blockers and reviews only the delta since its record. Then run the gate again. A review that returns Fix first stops the publish.
- Any other `FAIL` line (a ❌, a stale QA report): stop and list each failing check with the fix it names. A stale QA report needs `/qa-test`, which re-tests only the lines the new changes touch. Continue only when the user says to publish anyway.
- An `ASK` line (no QA report, no review record, a ❓ nobody accepted, debug-looking lines): show each entry and ask with `AskUserQuestion` whether to continue or stop. For a ❓ the user lets through, write `ℹ️ Accepted: <their reason>` under that line in the report, so `/qa-post` and the next gate pass it.
- Exit 0: continue. An `INFO qa-posted` line goes into the summary as a reminder to run `/qa-post`.

### 2. Draft and approve once

Collect without asking: the ticket ID (follow `~/.claude/skills/_shared/ticket-id.md`), the files (every changed and untracked file that `sh ~/.claude/skills/ready-check/references/diff.sh --name-only` lists, minus ignored ones) and the commit type from the diff. Ask only for a value you cannot derive: no ticket ID found, a type that is not obvious, or a changed file that looks unrelated to the ticket.

Draft, then show together:
- the commit message in the `/git-commit` format
- when no MR exists for the branch (`glab mr list --source-branch`), the MR title (the commit subject) and the description from `/mr-create` step 2, built from the snapshot and, when `.claude/scratch/<TICKET>/qa/report.md` exists, from the report's Testing lines. Ask for testing details only when no report exists.

The description follows `/mr-create`'s Description Style, size limit included.

Then ask once with `AskUserQuestion`: publish as shown, edit first, or stop; and, when the project has a Deploy section, whether to start the build and test jobs of the pipeline for `/qa-deploy`, yes by default. An edit arrives as text: apply it and publish without a second approval. The approval covers the commit, the push, the MR with that title and description, and the Slack post.

An MR already exists: draft the commit message only, and update its description only when the user asks for it.

### 3. Commit (`/git-commit`)

Commit the listed files with the approved message. The child's questions and its pause are skipped.

### 4. Push (`/git-push`)

Push the branch to the remote. Creates a feature branch from main if needed.

### 5. Create the MR (`/mr-create`)

Create it with the approved title and description. The child's questions and its approval are skipped. If an MR already exists for the current branch, skip creation.

### 6. Post to Slack

Only after step 5 created an MR, or after a description update that the user asked for was applied. Send the message that `/mr-create` step 3 builds to the private channel `#dev-merge-requests` (id `C03AJAUKJVB`) with the Slack connector's `slack_send_message`. Load the tool with `ToolSearch` first when it is deferred. The id failing: find the channel with `slack_search_channels` (`channel_types` `public_channel,private_channel`). Invoking `/git-publish` is the approval for this one message. Never @-mention anyone, post to any other channel, or post twice for the same MR.

Print the message link in the summary. When the post fails, copy the message with `printf '%s' "<message>" | pbcopy`, say so and leave it for the user to paste.

### 7. Start the deploy builds

Only when the user said yes in step 2 and the MR exists. Read `~/.claude/skills/qa-deploy/SKILL.md`, skip its Claude desktop app section (these steps run in this session) and the QA sub-task paragraph of its step 1, and run its steps 1 to 3, then the build and test rows of its step 5 for the services the MR touches. Play the manual build and test jobs and stop there: do not wait for them and play no deploy job. They run while the user posts the QA evidence, and `/qa-deploy` later reuses the finished builds. Never play a job on the Deploy section's never-play list.

### 8. Summary

Print it by `~/.claude/skills/_shared/output-style.md`:

```markdown
## Git Publish - PROJ-1234

5 passed, 1 skipped

| Step | Result | Detail |
| --- | --- | --- |
| Gate | passed | QA, review and debug scan pass |
| Commit | passed | `abc1234` fix(auth): handle timeout, PROJ-1234 |
| Push | passed | `PROJ-1234` to origin |
| MR | passed | `!123` to `main`, auto-merge on |
| Slack | passed | posted to `#dev-merge-requests` |
| Deploy builds | skipped | declined |

- **MR:** <URL>
- **Slack:** <message link>
- **Pipeline:** <URL>, jobs started: <names>
- **Note:** <each INFO gate line, such as a QA report not posted yet>

Next: /qa-post once the QA sub-task exists (it appears after the story moves to In Review), then /qa-deploy
```

A failed step is **FAILED** with the reason in Detail, and the steps after it show `skipped`.
