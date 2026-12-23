---
name: ready-check
description: Optional status check after /qa-test - prints the publish gate: whether QA passed on the current code, whether the /code-check review is current and whether the diff adds debug code. /git-publish runs the same gate as its first step, so this skill is for a look at the status without publishing. Reads and reports only: it launches no review and changes no file. Use when the user wants to check if their work is ready, says "am I done?", "is this ready?", or "check before publishing".
argument-hint: "<ticket ID, e.g. PROJ-1234>"
disable-model-invocation: true
---

# Ready Check

Optional: `/git-publish` runs this same gate as its first step and stops on a failure, so run `/ready-check` only to see the status without publishing. It answers one question: can `/git-publish` go ahead. It runs the deterministic gate and reports: the `/qa-test` report has no ❌ and no unaccepted ❓ and still matches the code, the `/code-check` review is current for this tree, and the diff adds no debug code. It launches no review, runs no test and edits no file, so it never changes what QA tested.

## Workflow

### 1. Detect the ticket ID

Follow `~/.claude/skills/_shared/ticket-id.md`.

### 2. Run the gate

```bash
sh ~/.claude/skills/git-publish/references/gate.sh <TICKET>
```

`<TICKET>` is the ID from step 1, or `-` when there is none. Run nothing else.

### 3. Summary

Print it by `~/.claude/skills/_shared/output-style.md`. Each gate line is a row: `PASS` `passed`, `ASK` `unverified`, `FAIL` **FAILED**, with the line's text in Detail. An `INFO` line becomes a `**Note:**` line.

```markdown
## Ready Check - PROJ-1234

All 3 passed

| Gate | Result | Detail |
| --- | --- | --- |
| QA | passed | no failed or open unverified line, matches the code |
| Review | passed | Ship on the current code |
| Debug | passed | no debug lines added |

Next: /git-publish
```

The last line is the first rule that matches:

- A `review` line that is not `PASS`: `Next: Run /code-check first (it verifies only the delta). A change to product code makes QA stale: run /qa-test after it.`
- A `qa` line that is not `PASS`: `Next: Run /qa-test (a later round re-tests only the lines the new changes touch).`
- A `debug` line that is not `PASS`: `Next: Remove the debug lines, or confirm that they are intended.`
- Everything `PASS`: `Next: /git-publish`.
