---
name: qa-post
description: Post the /qa-test evidence of a ticket as a comment on its QA sub-task. A script builds the comment from the local report, shows the text for approval, uploads the screenshots, posts the comment, reads it back and records its URL in the report. Use after /git-publish, or when the user says "post the QA report", "post the evidence" or "comment the QA on the ticket".
argument-hint: "<ticket ID, e.g. PROJ-1234 (optional)>"
disable-model-invocation: true
---

# QA Post

Post the finished QA report to the ticket's QA sub-task. The report is the source: the comment is a mechanical transform of it, built by `references/build-comment.py`, so the comment never drifts from what `/qa-test` rated.

`DIR` = `<repo root>/.claude/scratch/<TICKET>/qa/`. `B` = `~/.claude/skills/qa-post/references/build-comment.py`.

## Workflow

### 1. Report and QA sub-task

Ticket ID: follow `~/.claude/skills/_shared/ticket-id.md`.

No `DIR/report.md`: stop and say `/qa-test` has not run.

Read the project's QA section (`.claude/local/qa.md`, else the QA section of the project's `CLAUDE.md` files) for the QA sub-task rule and the comment headings.

Find the QA sub-task by "Finding the QA sub-task" in `~/.claude/skills/_shared/ticket-snapshot.md`, with the QA section's rule. It uses a match in the snapshot with no Jira call, and otherwise looks the sub-task up, retries for one created minutes ago and writes the match into the snapshot.

No match after the retries: stop and say the QA sub-task does not exist yet. Name the story's current status and say the sub-task appears after the story moves to In Review. Never create one.

### 2. Check the report

```bash
sh ~/.claude/skills/git-publish/references/gate.sh <TICKET> qa
```

- `FAIL` (no report, a ❌ line, a stale fingerprint): stop and list it. A ❌ is posted only when the user defers the issue to another ticket. Then post the evidence comment and one Issue comment per issue, built by hand from the Issue template in `~/.claude/skills/qa-test/references/jira-comment.md`.
- `ASK` (a ❓ with no `ℹ️ Accepted:` note): stop and list it. The user settles it in `/qa-test` first.
- `PASS`: read every `ℹ️ Accepted:` note. One that lists no rungs tried, or that gives a reason other than QA being unable to check the line either, stops the post: list it and send the user to `/qa-test` step 7. Post only a report that QA has nothing left to send back.

### 3. Preview and approval

```bash
python3 $B DIR/report.md --text --heading SETUP=<name> --heading CRITERIA=<name> ...
python3 $B DIR/report.md --list-images
```

One `--heading KEY=value` per heading in the QA section (`SETUP`, `CRITERIA`, `EVIDENCE`, `ADDITIONAL`, `AUTOMATED`). The `Baseline:` line names the last posted round, whose unchanged lines the comment leaves out. Round 1, or no posted round, has none.

Show the preview as readable text, with the absolute path of each screenshot under its caption, and ask whether to post it. Never @-mention anyone. An edit the user asks for goes into `DIR/report.md` first, then rebuild.

### 4. Upload the screenshots

Skip when `--list-images` prints nothing. Read `~/.claude/guides/atlassian-mcp.md`. The upload has no tool of its own: `discover` the operation name once, then `executeWrite`. Each upload link works once and expires after 2 minutes, so run the script for every screenshot in one command right after the phase 1 results, then step 5 without a pause.

1. One `uploadAttachmentToJiraIssue` phase 1 call per screenshot on the QA sub-task, with its absolute `filePath`. Send them in one message.
2. Per result: `python3 ~/.claude/skills/qa-post/references/upload.py DIR/uploads.json <png path> "<uploadCommand>" <collection>`, with `<collection>` from the same result. The script accepts only the Atlassian media upload call (`api.media.atlassian.com/file/binary`, or `mcp.atlassian.com/v2/upload/<id>` with `-L -X POST`), runs it without a shell and records the file id and collection. A v2 command carries no collection, so the fourth argument is required for it. Skip phase 2: a media node in the comment attaches the file.

### 5. Post

```bash
python3 $B DIR/report.md --uploads DIR/uploads.json --heading ... > DIR/comment.html
```

`not uploaded: <file>` lists screenshots to upload first. Read `DIR/comment.html` and post it with `addOrEditJiraIssueComment`, `contentFormat: "html"`, as a new comment. Never edit an earlier round's comment.

### 6. Read back

Read the comment back. Every screenshot must appear as a media node. Take its URL as `<site URL>/browse/<QA sub-task>?focusedCommentId=<commentId>`, then record it:

```bash
python3 $B DIR/report.md --set-posted <URL>
```

## Output

Print it by `~/.claude/skills/_shared/output-style.md`:

```markdown
## QA Post - PROJ-1234, round 2

- **Posted:** <comment URL>
- **Baseline:** round 1
- **Screenshots:** 6 uploaded

Next: /qa-deploy
```

Leave out `Baseline` in round 1 and `Screenshots` when none were uploaded.
