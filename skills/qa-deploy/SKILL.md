---
name: qa-deploy
description: Deploy a pushed ticket branch to the shared QA environment through the manual jobs of its GitLab merge request pipeline, watch the build, test and deploy jobs to the end, prove from the job logs and the environment's health endpoint that every service deployed without errors and the database migrations ran, write the deploy report and post it as a comment on the ticket's QA sub-task after approval. Run after /git-publish. Use when the user says "deploy the ticket", "deploy to QA", "deploy my MR", "check that it deploys" or "run the deploy for QA".
argument-hint: "<ticket ID, e.g. PROJ-1234 (optional)>"
disable-model-invocation: true
---

# QA Deploy

Deploy the ticket's merge request to the shared environment and prove it deployed. Runs after `/qa-test` and `/git-publish`, on code that is already pushed.

A ✅ means the job log or the environment showed it in this run. A job that ended `success` is not enough on its own: each service also needs its log markers.

Read the project's Deploy section: `.claude/local/qa.md` when it exists, otherwise the Deploy section of the project's `CLAUDE.md` files. Required: the environment name and URL, the service map (changed path, then build, test and deploy job), the jobs never to play, and the log markers per service. Optional: the health check, the migration path and marker, the image tag rule, the comment heading and the QA sub-task rule. No Deploy section, or a required entry missing: stop and say what is missing.

Read `~/.claude/guides/glab-api.md` before the first `glab api` call.

`DIR` = `<repo root>/.claude/scratch/<TICKET>/qa/`.

## Claude desktop app

When `mcp__ccd_session__start_session` is in the tool list, loaded or deferred, the deploy runs in a nested session and this session only starts or reuses it: follow "Start or reuse" in `~/.claude/skills/_shared/agent-brief.md` and run no workflow step here. Skip this section when this session's brief says it is the deploy session, or when the tool is absent.

- **Why a nested session:** the run is 20 to 60 turns of mechanical job handling, and a nested session starts with a small context instead of the 200k tokens of the implementation session.
- **Model and effort:** the Deploy section's deploy session model and effort.
- **`Change` line:** what the merge request changes. **`Touches` line:** the services it reaches. **`Context`:** none unless the conversation holds a deploy decision.
- **Reuse message adds:** read the merge request and the pipeline fresh. List the branch and any deploy decision.
- **Asked there:** the posting approval.

## Workflow

### 1. Ticket and merge request

Ticket ID: follow `~/.claude/skills/_shared/ticket-id.md`.

The merge request is the open one whose source branch carries the ticket ID: `glab mr list --source-branch <branch>`. None: stop and say `/git-publish` has not run.

Read the MR (`glab api "projects/:fullpath/merge_requests/<iid>"`) for `sha` and `head_pipeline`.

- The current branch is the ticket branch: `git rev-parse HEAD` must equal the MR `sha` and `git status --porcelain` must show no tracked change. Otherwise stop: the deploy would prove code that differs from the code under review.
- The current branch is another one: deploy the MR as pushed and say so in the summary. Never switch branches for this skill.

Find the QA sub-task by "Finding the QA sub-task" in `~/.claude/skills/_shared/ticket-snapshot.md`, with the project's sub-task rule. No rule or no match after the retries: deploy and say in the summary that there is nowhere to post, and that the sub-task appears after the story moves to In Review.

### 2. Scope

List the MR's changed files with `sh ~/.claude/skills/ready-check/references/diff.sh --name-only` when the current branch is the ticket branch (step 1 proved it equals the MR), else from `merge_requests/<iid>/diffs?per_page=100` piped through a filter that keeps only `new_path`, so no diff body enters the conversation. Map each path to a service with the Deploy section's service map. Keep the services that have a deploy job for the environment.

- A changed file under the Deploy section's migration path marks that service as **migrating**.
- A path that matches no service: name it in the summary.
- No service matched: stop and say there is nothing to deploy.

### 3. Pipeline

Use the MR's `head_pipeline`. A merged-results pipeline has its own `sha`, different from the MR `sha`: never compare the two, and build the expected image tag from the pipeline's `sha` with the Deploy section's tag rule.

`head_pipeline` missing, `canceled` or `failed` before the build jobs ran: create one with `glab api -X POST "projects/:fullpath/merge_requests/<iid>/pipelines"` and use it.

List its jobs and keep, per service, the build, test and deploy job with their ids and statuses:

```bash
sh ~/.claude/skills/qa-deploy/references/jobs.sh <pipeline id> <job name>...
```

It prints `name status id` per job and pages through the whole pipeline. A pipeline can hold more than 100 jobs, so a single `per_page=100` call can miss the one you need.

### 4. Environment preflight

- Read the environment's last deployment (`environments?name=<env>`, then `environments/<id>` → `last_deployment`). Note who deployed what and when: this deploy replaces it, and the summary says so.
- The last deployment's `status` is `running` or `created`: another deploy to this environment is in flight. Stop and ask. Two deploys at once leave a mixed environment.
- Run the health check and keep its output as the "before" value.

State in one line which services will deploy, to which environment and what they replace. Then start. Invoking the skill is the approval for the deploy.

### 5. Build and test

For each service, bring the build and test job forward:

| Job status | Action |
| --- | --- |
| `success` | Nothing. A finished build is reused |
| `manual` | Play it: `glab api -X POST "projects/:fullpath/jobs/<id>/play"` |
| `created` | Waits for the job before it. Nothing |
| `pending`, `running` | Already started. Nothing |
| `canceled` | Retry: `glab api -X POST "projects/:fullpath/jobs/<id>/retry"`, and use the new job id |
| `failed` | Read its trace (step 7) first. Retry once only when the log shows a runner or network failure. A failing spec, a compile error or an image scan finding is ❌ with the failed step named |

Then wait for every build and test job of every service in one background command, and end the turn until it reports:

```bash
sh ~/.claude/skills/qa-deploy/references/wait-jobs.sh <pipeline id> <job name>...
```

It prints each status change and exits 0 when all jobs succeeded. A non-zero exit: the last lines say why (a failed, canceled or missing job, an HTTP 4xx, a timeout). Exit 4 means a job still sits at `manual`: its play did not take. Start it with `run_in_background`. Never poll in the foreground and never `sleep`.

**Play only the jobs in the service map.** A job in the Deploy section's never-play list stays untouched, whatever its name suggests.

A service rated ❌ here is not deployed. The other services go on.

### 6. Deploy

When a service's test job is `success`, its deploy job turns `manual`. Play it, then wait for all deploy jobs with the same script in the background.

**Never retry a failed deploy job**, whether it failed in this run or was already `failed` when the run started. A deploy can scale the environment down before it fails, so a second run on top hides what broke. Rate it ❌, quote the failing log lines and say in the summary that the environment may be down. A deploy job that is already `success` for this pipeline is verified in step 7, not played again.

### 7. Verify

Check each deploy job with one script call. It reads the job status and trace, strips the log noise, and tests the image tag and every marker as a fixed string:

```bash
sh ~/.claude/skills/qa-deploy/references/verify-deploy.sh <job id> '<expected tag, or ->' '<marker>' '<marker>'...
```

Pass the Deploy section's markers for the service, with every placeholder expanded to the values the Deploy section lists, plus the final success line, and the migration marker for a migrating service. It prints `PASS` or `FAIL` per check with the matching trace line under each pass, and the last 15 lines of the trace when anything fails. The matching lines are the Evidence block of the report. Exit 0 means every check passed.

Per service, ✅ needs all of:

1. The job status is `success`.
2. Every log marker the Deploy section lists for the service is in the trace.
3. The trace carries the expected image tag, when the Deploy section gives a tag rule.
4. A migrating service: the migration marker is in the trace. Say what the marker proves and no more. When the log shows only that the migration step exited cleanly, the line reads "migration step succeeded", never a list of migrations you did not see. Name a migration only when the Deploy section gives a way to observe its effect on the environment and you observed it, before and after.

Then run the health check again. The environment line is ✅ when the endpoint answers and its value changed from the "before" value in the way the Deploy section describes. A service with no health check gets no environment line.

Anything else is ❌, with the log lines that show it.

### 8. Report

Write `DIR/deploy.md`:

````markdown
# Deploy - PROJ-1234 - <story summary>

| Field | Value |
| --- | --- |
| Date | 2026-10-15 14:02 |
| Environment | <name> (<URL>) |
| Commit | `<MR sha, 10 chars>` |
| Pipeline | <pipeline URL> |
| Replaced | <ref and user of the previous deployment> |
| QA sub-task | PROJ-1240 |
| Posted | no |

## Deploy

- ✅ <service> deployed to <environment> - <job URL>
  - ✅ Database migrations ran
- ❌ <service> failed at <step> - <job URL>
- ✅ <environment> is up on the new build: <health value before> → <after>

## Evidence

```text
<the marker lines from the trace, a few per service>
```
````

### 9. Post to the QA sub-task

Skip when there is no QA sub-task. **Post only when every line is ✅.** With a ❌, show the report and stop: the fix comes first, and the next run is a new deploy.

1. Build the comment from `references/jira-comment.md`.
2. Show it as readable text and ask whether to post it. Never @-mention anyone.
3. On approval, read `~/.claude/guides/atlassian-mcp.md` and post with `addOrEditJiraIssueComment`, `contentFormat: "html"`, as a new comment. Never edit the `/qa-test` evidence comment or an earlier deploy comment: the deploy comment follows the evidence comment as its own entry.
4. Read the comment back and write its URL into the report's `Posted` row.

### 10. Summary

Print it by `~/.claude/skills/_shared/output-style.md`:

```markdown
## QA Deploy - PROJ-1234

All 2 passed

| Service | Result | Detail |
| --- | --- | --- |
| <service> | passed | deployed, migrations ran |
| <environment> | passed | health `<before>` → `<after>` |

- **Environment:** <name>, replaced <ref> deployed by <user>
- **Report:** `.claude/scratch/PROJ-1234/qa/deploy.md`
- **Posted:** <comment URL>  OR  not posted - <reason>
- **Not deployed:** <path with no service>

Done: the MR is on <environment>
```

Leave out `Not deployed` when every changed path mapped to a service. A **FAILED** row names the failed step and the job URL in Detail, and the last line reads `Next: fix it, then /qa-deploy again`.
