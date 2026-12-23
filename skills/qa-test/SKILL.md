---
name: qa-test
description: Developer QA of a ticket on the local stack, with evidence. Turns the story's ACs and the branch diff into a test plan, runs it through the Playwright MCP, the API and the database, self-reviews the coverage, restores every setup change, captures cropped screenshots, writes the local QA report that the /git-publish gate reads, and hands the evidence comment to /qa-post. Round 2 and later re-test only the lines the new changes touch. Closes every line it expects to rate ❓ by emulation, stubs or specs before it accepts one, and posts only a round QA has nothing left to send back. Use when the user says "QA this", "test the ticket", "make QA evidence" or "do the QA test".
argument-hint: "<ticket ID, e.g. PROJ-1234 (optional)>"
disable-model-invocation: true
---

# QA Test

Developer QA with evidence. Always on the local stack: never a shared, deployed or production environment.

A ✅ means you watched it happen in this run. A false ✅ ships a bug; when you could not observe something, rate it ❓.

The browser is the Playwright MCP, started with `--isolated`, `--caps=testing`, `--snapshot-mode none`, `--image-responses omit`, `--console-level error`, an `--output-dir` outside the repo and `--secrets` set to a dotenv file that holds only the test passwords and API keys. Every value in that file is redacted from tool output, so a URL, email or short word in it garbles snapshots and generated code. Its tools take an element's `ref` from `browser_snapshot` or a unique selector. An action returns no page snapshot: after the page changes, take a `browser_snapshot` before you use a `ref`. A screenshot returns no image: read its PNG file to see it.

Read the project's QA section: `.claude/local/qa.md` when it exists, otherwise the QA section of the project's `CLAUDE.md` files. Required: the local URLs, the freshness check, the test-user file, the sign-in form, the database command and the standard Additional Testing lines. Optional: the migration check, the server log command, the API key scheme with the path of the secrets file, the QA sub-task rule, the comment headings, the automated-spec framework and its conventions, the fingerprint excludes, the known local limits and the QA session model and effort. No QA section, or a required entry missing: stop and say what is missing. Apply the section's other notes while you test.

`DIR` = `<repo root>/.claude/scratch/<TICKET>/qa/`. The report, the ledger and every screenshot live there. `<TICKET>` is the ID detected in step 1, before resolving to the parent story: the same ID `/code-check`, `/ready-check` and `/git-publish` detect. `DIR/plan.md` holds the approved plan of the latest round.

## Claude desktop app

When `mcp__ccd_session__start_session` is in the tool list, loaded or deferred, the testing runs in a nested session and this session only starts or reuses it: follow "Start or reuse" in `~/.claude/skills/_shared/agent-brief.md` and run no workflow step here. Skip this section when this session's brief says it is the QA session, or when the tool is absent.

- **Why a nested session on the shared checkout:** the run is mostly mechanical clicking, and the plan is shown for approval before anything executes. The freshness check, `DIR`, the ledger and the fingerprint all describe the code that is running.
- **Model and effort:** the QA section's QA session model and effort.
- **`Context` line:** anything from this conversation that the test plan needs, such as agreed behaviour, known gaps and earlier rounds.
- **Reuse message adds:** step 2 decides the round number from `DIR`. List the new commits, the fixes for earlier ❌ and the agreed behaviour.
- **Asked there:** the plan approval with its ❓ and spec questions, the question about any ❓ that survives the closing ladder, and the posting approval.

## Workflow

Before each question that waits for the user, send one `PushNotification` line that names what the session waits for, when that tool is in the tool list. A QA session often sits at its first question for hours.

### 1. Ticket and QA sub-task

Ticket ID: follow `~/.claude/skills/_shared/ticket-id.md`.

Load the ticket snapshot: read `~/.claude/skills/_shared/ticket-snapshot.md` and follow it. When the ticket is a sub-task, use its parent story. Take the story's ACs from the snapshot verbatim, sub-bullets included. Never merge, reword or invent one. No ACs: stop.

Read every comment in the snapshot. Behaviour agreed in a comment but missing from the ACs becomes an Additional Testing line, never an AC.

The QA sub-task is the story's sub-task that matches the QA section's sub-task rule. No rule or no match: run locally and say in the summary that there is nowhere to post. Never create one.

### 2. Preflight

- `browser_verify_text_visible` is in the tool list. Missing: stop and say the Playwright MCP needs `--caps=testing`.
- Every URL in the QA section answers (`curl -s -o /dev/null -w '%{http_code}'`). Down: stop and ask the user to start it. Never start a long-running server.
- `DIR` is git-ignored: `git check-ignore -q "$DIR/report.md"`. Not ignored: stop and ask the user to ignore it, so screenshots never reach a commit.
- The running code is the code under test. Run the QA section's freshness check for every service the diff touches. A failed compile leaves the previous build serving, so every result would describe old code. Stale or failed: stop and say which service.
- The code review is current: `sh ~/.claude/skills/git-publish/references/gate.sh - review`. `PASS`: go on. A missing review, a review made for older code or a verdict other than Ship: ask once whether to run `/code-check` first or to test anyway. A review fix changes the code and makes this QA stale, so the review comes first. Testing anyway goes into the summary as "review not current".
- The diff adds a migration: run the QA section's migration check. Exit 0 proves nothing; each new migration must show as applied. Not applied: stop and say which. No migration check in the QA section: stop and say it is missing.
- `DIR/ledger.md` has a row not marked restored: stop and list it. A leftover change would skew this round.
- `DIR/report.md` exists: rename it to `DIR/report-round-<N>.md`. This run is round N+1 and selects its lines in step 3. Otherwise round 1.

### 3. Diff scope

The changed files are the set the fingerprint covers: `git diff --name-only $(git merge-base main HEAD)` plus untracked files, minus tests and docs. Read each hunk, and the whole file when the hunk is not enough. Note for each:

- **Layer:** where the change takes effect. A controller or DTO shows in a response, a worker, listener or cron in its own trigger plus a row or log line, a template in the UI. A line verifies at that layer: a worker change is not proven by a UI toast.
- **Callers:** for every changed export, route, payload, column or permission, `git grep -l '<symbol>'` outside the diff. Each caller that could break is a regression candidate.
- **Branches:** every new validation, error branch, feature flag read and async hand-off (queue, cron, event, webhook, email).
- **Specs:** the spec files the diff touches, and what they already cover.
- **Files per line:** every plan line in step 4 records the changed files it exercises: the files of its layer and the callers found here. A regression line takes the files of the callers it guards. Round 2 selects lines by these files.

**Round 2 and later.** Read the previous round's `DIR/report-round-<N>.md` and `DIR/plan.md`, then run the report's fingerprint command now and compare its output with the report's Fingerprint block. A line that differs is a changed file. No `DIR/plan.md`, or no Files cell in it: run a full round. Otherwise rate each line of `DIR/plan.md`:

- **Re-test** when the previous round rated it ❌ or ❓ without an accepted note, when a changed file is in its Files, when its Files cell is empty, or when the ticket snapshot now words it differently.
- **Carry** every other line: copy its rating and evidence from the previous round and add `ℹ️ Carried from round <N>: its files are unchanged`. The ✅ was observed on identical code for that line.
- The user may ask for a full round. Then every line is re-tested.

Every changed file must be in the Files of at least one re-tested line, because the round writes a fresh fingerprint over all of them. A changed file that no line lists gets a new line (a regression line for the callers it touches, as in the rules above) or the round becomes a full round.

The carried and re-tested lists go into the plan in step 4.

### 4. Test plan

Read `references/evidence-rules.md`.

One row per AC in ticket order, with its sub-bullets:

| ID | Line | Check | User | Files | Evidence |
| --- | --- | --- | --- | --- | --- |
| `AC1`, `AC1.1` | AC text, verbatim | The action and the expected result, concrete enough to fail | Role from the test-user file | Changed files from step 3 | `screenshot`, `request`, `query` or `log` |

A permission or visibility AC gets an allowed user and a denied user. Then the Additional Testing lines, numbered `ADD1`, `ADD2`, each drawn from step 1 or step 3:

- the QA section's standard lines that the diff touches
- one negative line per new validation or error branch
- both states of every feature flag the diff reads
- every async outcome, read only after it settles: poll, never one look
- the boundaries the diff handles: empty list, first item, page limit, max length, null versus absent
- a data migration's effect on existing rows
- one regression line per caller that could break
- behaviour agreed in ticket comments

Setup the plan needs, such as a feature flag, a created user or record, lists its restore next to it.

**Likely ❓.** List every line that you expect to rate ❓ on the local stack, from the QA section's known local limits and from step 3: a webhook the local stack rejects, a consumer or scheduled job that does not run locally, an external account or site the local data lacks, a manual production step. Give each the rung of the closing ladder that you will use. An AC that the code contradicts or that reads two ways is not a gap to test around: it goes to the user with your recommended reading, and the answer goes into the line's Check.

**Closing a ❓.** A ❓ is a last resort, not a rating to wave through: a line that QA can check on the deployed stack comes back to the developer. Before a line stays ❓, climb this ladder and stop at the first rung that shows the line's result:

1. **Real trigger.** Set up the data, flag, role or time on the object so the real path fires.
2. **Emulated trigger on the real code path.** Send the inbound webhook payload, hand the event or Kafka message to the real consumer, or run the queue or cron processor on its real service, from a one-off harness against the local database. Read the resulting rows, log lines or response. Rate ✅ and name the emulation in the ℹ️ note.
3. **Stubbed boundary.** Replace only the outermost external client (carrier, payment site, mail, storage) and run the rest for real.
4. **Spec.** A spec that feeds the line's inputs to the unit and asserts the result, run this round. It closes a line whose behaviour sits wholly inside one unit (a payload builder, a validation branch, a permission matrix) as ✅ with `ℹ️ Spec: <file> <test>`. A line that spans services stays ❓.

Every rung's setup gets a ledger row like any other setup. A rung that fails goes into the ℹ️ note with its reason. A ❓ is accepted only when every rung failed and QA could not check it either: a production-only step, or an external account nobody here has. The `ℹ️ Accepted:` note lists the rungs tried and says why QA cannot check it.

Show the plan, the Likely ❓ table (line, why, way around it) and, in round 2 and later, the re-test and carried lists. Then ask once, in one `AskUserQuestion`:

1. Run the plan as shown, or edit it first.
2. Likely ❓, skipped when there are none: every rung of the ladder runs without asking. Ask per line only about a rung that writes to a shared site, spends money or touches real data: run it or skip it. A line whose rungs all fail or are skipped goes to the question in step 7.
3. Which API-contract or UI-flow ACs get an automated spec. None is a valid answer. Skipped when the QA section names no automated-spec framework.

Wait for the answers. An edit or a per-line choice arrives as text: apply it and run the plan without a second approval.

### 5. Execute

Note the start time as `SINCE` (`date -u +%Y-%m-%dT%H:%M:%SZ`). Write the approved plan to `DIR/plan.md`: every row with its ID, Files and the ❓ decisions. Round 2 and later write the re-tested and carried rows.

Every setup change gets a row in `DIR/ledger.md` before you make it: `| change | value before | restore | restored |`. Read the current value first: that read makes the restore correct. The restore is the exact command or UI action.

Run the plan grouped by user. Per user: open the sign-in form, fill in that user's email from the test-user file and, as the password, the password's variable name from that file, such as `ACCOUNT_PASSWORD`. `--secrets` types the real value, so the password never enters the conversation. Sign-in rejected: stop and say the Playwright MCP needs `--secrets`. Run that user's lines, then `browser_close`. The next navigation opens a fresh in-memory profile, so sessions never mix. Still signed in after `browser_close`: stop and say the Playwright MCP needs `--isolated`.

Per line:

- **UI**: act on the page, then `browser_take_screenshot` with `target` = the element that proves the line, `type: "png"`, `scale: "css"` and `filename` = the absolute path `DIR/r<round>-<id>-<slug>.png`, with the ID in lowercase and its dots as hyphens (`ac1-1`). A flow of several steps (navigate, click, fill, wait for the settled state) is one `browser_run_code_unsafe` call that ends by returning what the page shows. Sign-in keeps its own steps, so the password stays a `--secrets` variable. Take a `browser_snapshot` only when you need a `ref`. Read the PNG back and confirm it shows what the caption claims. When an earlier round has a screenshot of the same check, give the new one the same name after its `r<round>-` prefix, and once the new one is confirmed, delete every earlier round's file with that name.
- **Check**: rate a UI line with the `browser_verify_*` tool that fits (`_text_visible`, `_element_visible`, `_value`, `_list_visible`). A pass is the ✅. For an absent element, first `browser_wait_for` something that proves the page settled; the verify failure is then the evidence.
- **API**: trigger the call from the UI or with `browser_evaluate` `fetch`, then `browser_network_requests` with `static: false` and `browser_network_request` for the call. Record method, path and status.
- **API key**: `sh ~/.claude/skills/qa-test/references/api.sh <secrets file> <KEY VARIABLE> <QA section's API key scheme> <METHOD> <URL> ['<json>']`. `<secrets file>` is the dotenv file the Playwright MCP's `--secrets` points at, and the test-user file gives the key's variable name. The script loads the key from the secrets file, so the key never enters the conversation. Never read or print the secrets file. The last output line is `HTTP <status>`. Use it for API-key lines and the cross-account line.
- **DB**: a read-only `SELECT` through the project's database command.
- After the last UI step of each line, `browser_console_messages` with `level: "error"`. A new error is a finding even when the line passes. Send the PNG read-back, the `browser_verify_*` call and this console check in one message: they are independent, so one turn does the work of three.

After each user's lines, run the QA section's server log command from `SINCE`. A new error, such as a swallowed 500 or a `TypeError`, is a finding even when every line passed. An async line counts only once its log line or row has settled.

Rate each line: ✅ verified, ❌ failed, ❓ not verifiable locally or the AC is ambiguous. Give ❓ and any surprising ✅ an ℹ️ note. A ❓ that the user accepted in step 7 gets `ℹ️ Accepted: <reason>`.

Write and run the approved specs with the QA section's framework and conventions. When that framework is Playwright, start a UI spec from the code each browser action returned. Record each spec and its result.

### 6. On ❌

A ❌ does not stop the run. Record what you saw and run every remaining line that does not depend on it. A line that depends on it is ❓ with an ℹ️ note naming the ❌. Re-run a surprising ❌ once before you keep it.

After the last line, write each ❌ into the report in the `Issue #N` shape from `references/report-template.md`, find its cause in the code and propose the fix. After the fix, the next `/qa-test` run is a new round.

### 7. Self-review

Before the report, check each and fix what you can now. What you cannot becomes ❓ with an ℹ️ note.

1. Every ✅ rests on something seen in this run: a verify pass, a screenshot read back, a response, a row or a log line.
2. A line backed only by reading code is ❓. A spec closes a line only as rung 4 of the closing ladder.
3. A line that passes only because of setup you added, and not because of the change, is ❓ unless that setup is what the AC describes.
4. Every changed file from step 3 has a line that exercises it, and every caller that could break has a regression line.
5. Every new validation and error branch has a negative line. Every feature flag was tested off as well as on.
6. Every async outcome was read after it settled.
7. Every new migration showed as applied.
8. A bug ticket: its own steps to reproduce were followed exactly and no longer reproduce.

Re-read the ACs from step 1 against the plan: one rating per AC and sub-AC, in ticket order.

**Remaining ❓.** Climb the closing ladder for every ❓ now, while the setup is still in place, and re-rate the lines. Never ask first. A line whose rungs all failed goes into one `AskUserQuestion`, before the report, with the rungs tried and why each failed. The user accepts it only when QA could not check it either. A line the user does not accept stays ❓ without an `ℹ️ Accepted:` note, and the round is not posted.

### 8. Restore

Restore every ledger row, newest first. Confirm each one by reading the value again, then mark it restored. A row that will not restore stays unmarked and goes in the summary. Run `browser_close`.

### 9. Report

Write `DIR/report.md` from `references/report-template.md`, with a rating for every line of the round: re-tested lines from this run, carried lines from the previous report. Run the fingerprint, with the QA section's fingerprint excludes as the second argument when it names any:

```bash
sh ~/.claude/skills/qa-test/references/fingerprint.sh main '<excludes>'
```

The Fingerprint block holds the exact command on its first line and the output below it. The `/git-publish` gate, `/qa-post` and the next round rerun that command and compare, so QA goes stale when the code changes after it.

**The report is about the change, not about your machine.** QA reads it, so it holds what was verified and what was seen. Local struggles stay out of every part of it, notes and evidence captions included: out-of-memory kills, failed installs or builds, restarts, stale containers, files copied or restored by hand, worker or shard settings, retries, and errors from local credentials or sandboxes. Put them in `DIR/local-notes.md`, and in the step 11 summary only when the user has to act. A `ℹ️` note that the workflow requires (`Spec:`, an emulated trigger, `Accepted:` with its rungs, `Carried`) stays, worded as how the line was checked.

### 10. Post to the QA sub-task

Skip when there is no QA sub-task. A round with ❌ is posted only when the user defers the issue to another ticket, and then with its Issue comment. Post only a round that QA has nothing left to send back: every line ✅, or a ❓ accepted because QA could not check it either. A ❓ with no `ℹ️ Accepted:` note, or whose note gives another reason or lists no rungs tried, is not posted: it goes back to step 7.

`/qa-post` posts a finished report on its own too, so the user may leave posting until after `/git-publish`: ask once whether to post now or leave it for `/qa-post`. Post now: read `~/.claude/skills/qa-post/SKILL.md` and follow it with `TICKET` and `DIR`.

### 11. Summary

Print it by `~/.claude/skills/_shared/output-style.md`:

```markdown
## QA Test - PROJ-1234, round 2

4 passed, 1 unverified (re-tested 3, carried 2)

- **Report:** `.claude/scratch/PROJ-1234/qa/report.md`
- **Posted:** <comment URL>  OR  not posted - <reason>
- **Not restored:** <ledger row>

**Needs you:**
- <each unverified line with no accepted note, and each failed line to fix or defer>

Next: /git-publish  OR  fix the failed or unverified lines, run /code-check, then /qa-test
```

Leave out `Not restored` when every ledger row is restored, and `Needs you` when nothing waits. The last line is `Next: /git-publish` when every line is ✅ or an accepted ❓.
