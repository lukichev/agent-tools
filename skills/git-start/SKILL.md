---
name: git-start
description: Start work on a new feature or ticket by creating a branch. Takes a Jira ticket (e.g. PROJ-1020) or a feature name. Defaults to branching from main. Supports stacking via "onto <parent>". If no "onto" is given but the current branch looks like a ticket, asks before defaulting to main. If a Jira ticket is provided, writes its ticket snapshot, reads the epic and linked tickets and enters plan mode. Use when the user says "start on PROJ-1020", "create a branch for...", "begin feature Y".
argument-hint: "<TICKET-123 or feature-name> [onto <PARENT-TICKET>]"
disable-model-invocation: true
---

# git-start

Set up a branch and context for new work.

## Steps

### 1. Parse the argument

Strip a trailing `onto <parent>` / `on <parent>` and keep `<parent>` as the **explicit base**. The remainder is a Jira ticket (the pattern in `~/.claude/guides/ticket-id.md`) or a feature name (slugify: lowercase, hyphenate).

### 2. Determine the base branch

1. **Explicit `onto <parent>`**: base = `<parent>`.
2. **No explicit base, current branch holds a ticket ID**: `AskUserQuestion`, stack on the current branch or branch from main.
3. **Otherwise**: base = `main`.

Tell the user which base was chosen.

### 3. Update the base branch

```bash
git fetch origin <base>
git checkout <base>
git pull --ff-only origin <base>
```

If `--ff-only` fails (a parent ticket branch was rebased upstream), stop and ask. Do not `reset --hard`, local commits may be unpushed work.

### 4. Create the branch

```bash
git checkout -b <branch-name>
```

Branch name = ticket ID or slugified feature name.

**Worktree variant**: if the user asks ("in a worktree", "isolated"), use `EnterWorktree` with `<branch-name>` based off `<base>` instead. Rename `worktree-<branch-name>` to `<branch-name>` at once.

### 5. Jira ticket: research and plan

1. Write the ticket snapshot: read `~/.claude/guides/ticket-snapshot.md` and follow it. `/code-check`, `/qa-test`, `/mr-create`, `/qa-deploy` and `/qa-post` read that file instead of fetching the ticket again. It holds the description, ACs, comments, links and remote links, so no research agent runs.
2. Read the parent story or epic and every linked ticket in full with `getJiraIssue` and `listJiraIssueComments`. The snapshot lists their keys under Parent and Linked tickets.
3. **Confluence links.** Collect every Confluence page that the snapshot's remote links, the smart links in the description, any `/wiki/spaces/` URL in the description or the comments, and the tickets read in step 2 reference. List them by title with `AskUserQuestion`, `multiSelect: true`, and ask which to read. Read the chosen pages before you plan. Never read one without asking, and never skip the question when a link exists.
4. Enter plan mode. The plan maps each AC bullet to the code that handles it, or to the commit that already did, and lists AC that contradicts the code or a later ticket. Its last line is the step after implementation: `/code-check`. Report conflicts in chat, never on Jira.
5. If the base is a parent ticket branch, note in the briefing that the MR must target `<parent>`, not `main`.

For a feature name, skip this step and confirm the branch.

### 6. Flow

Read `~/.claude/guides/ticket-flow.md`. It holds the order of the skills that follow and the reason for it. When the code is written, the next step is `/code-check`, and nothing is committed before `/qa-test` verifies it.

## Output

Print the summary by `~/.claude/guides/output-style.md`:

```markdown
## Git Start - PROJ-1234

4 passed, 1 skipped

| Step | Result | Detail |
| --- | --- | --- |
| Base | passed | `main`, by default |
| Branch | passed | `PROJ-1234` |
| Snapshot | passed | `ticket.md`, 6 comments |
| Epic and links | passed | PROJ-1200 and 2 linked tickets read |
| Confluence | skipped | none selected |

Next: Implement the plan, then /code-check
```

Base says how it was chosen: explicit `onto`, stack prompt or default. A feature name has no Snapshot, Epic and links or Confluence rows, and its subject is the branch name.
