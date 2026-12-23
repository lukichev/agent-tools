# agent-tools

Reusable Claude Code agents, skills and code style guides. Project-agnostic: copy or symlink into any project.

## Usage

Symlink or copy the directories into your project's `.claude/` folder. A symlink stays in sync:

```bash
ln -s /path/to/agent-tools/agents/ /your-project/.claude/agents
ln -s /path/to/agent-tools/skills/ /your-project/.claude/skills
# or
cp -r /path/to/agent-tools/{agents,skills} /your-project/.claude/
```

**The global symlinks are required.** Skills read each other by absolute path (`mr-review` reads `~/.claude/skills/ready-check/references/`, `git-publish` reads `~/.claude/skills/git-commit/`), and agents read guides the same way:

```bash
ln -s /path/to/agent-tools/skills        ~/.claude/skills
ln -s /path/to/agent-tools/agents        ~/.claude/agents
ln -s /path/to/agent-tools/guides        ~/.claude/guides
```

Point at a guide from your project's `CLAUDE.md`. Never `@import` it: an import loads the full guide (2-7k tokens) into every session. A pointer line loads nothing until Claude reads the guide:

```markdown
## Code Style

Before writing or reviewing Angular code, read `~/.claude/guides/angular.md` and follow it.
```

Most agents and skills read the target project's `CLAUDE.md`. Document the tech stack, module structure, conventions and domain terminology there.

## Agents

| Agent | Purpose |
|-------|---------|
| `code-reviewer` | One-pass review of a diff with a Ship or Fix first verdict. A relaunch on the same branch verifies prior blockers and reviews only the new delta. Quality checks on request |
| `atlassian-researcher` | Research a ticket or topic across Jira and Confluence. Escalation mode adds history, regressions and recommendations |
| `claude-optimiser` | Audit CLAUDE.md, agents, skills, hooks, settings and model selection |

## Skills

### Git workflow

| Skill | Purpose |
|-------|---------|
| `/git-start` | Branch from latest main for a ticket or feature name, optionally in a worktree. For a ticket it writes the ticket snapshot, reads the epic and linked tickets and enters plan mode |
| `/git-commit` | Stage files and create a conventional commit |
| `/git-push` | Push the branch. Creates a feature branch first when on main |
| `/git-rebase` | Rebase onto the MR target or main. Handles squash-merged parents |
| `/git-rebase-all` | Rebase every open MR in waves, parents first, via subagents |
| `/git-cleanup` | Prune merged branches, worktrees, stashes, agent memories and scratch folders, with verification |
| `/git-publish` | The deterministic gate (QA report, review currency, debug scan), one draft-and-approve step for the commit message and the MR description, then `/git-commit`, `/git-push`, `/mr-create`, the Slack post and the deploy builds |
| `/qa-test` | Local QA of the ticket's ACs and the diff's regression risks, with screenshot evidence, in its own cheaper session. Asks about likely ❓ before it runs. Round 2 and later re-test only the lines the new changes touch. Writes the report that the `/git-publish` gate reads |
| `/code-check` | Before `/qa-test`: AC completeness, debug artifacts and one code review, so review fixes land before QA and QA runs once on the final code |
| `/ready-check` | Optional status check: prints the publish gate that `/git-publish` runs as its first step. Launches no review |
| `/qa-deploy` | After `/git-publish`: deploy the MR to the shared QA environment through its pipeline's manual jobs, prove the deploy and the migrations from the job logs, comment on the QA sub-task. Needs a Deploy section in the project's `CLAUDE.md` |
| `/qa-post` | Post the `/qa-test` report to the QA sub-task: a script builds the comment and uploads the screenshots, a later round lists only what changed |

### GitLab merge requests

| Skill | Purpose |
|-------|---------|
| `/mr-create` | Create an MR, or update its description |
| `/mr-review` | Review an MR in a worktree: AC coverage, debug artifacts, hygiene, findings |
| `/mr-comment` | Post numbered `/mr-review` findings as inline diff comments |
| `/mr-status-check` | Dashboard of your open MRs: pipeline, comments, rebase, readiness |

### Atlassian

| Skill | Purpose |
|-------|---------|
| `/jira-create` | Create a Jira ticket in the standard format |
| `/jira-roast` | Verify a ticket's claims, AC and hygiene against the code |
| `/atlassian-research` | Research a ticket or topic via `atlassian-researcher` |
| `/escalation-research` | Investigate an escalation via `atlassian-researcher` in escalation mode |

### Other

| Skill | Purpose |
|-------|---------|
| `/postman-export` | Postman collection from the endpoints on the current branch |
| `/skill-create` | Create a skill or improve an existing one |
| `/session-name` | Compose the `[TICKET-123] Brief description` session name and put the `/rename` line on the clipboard |
| `/warp-session` | Open a new Claude session in Warp, split beside the current pane or in a new tab, with an optional name, prompt and claude flags. macOS only |

## Guides

Read on demand (see Usage), never `@import`ed.

| Guide | Path |
|-------|------|
| Angular 21 | `~/.claude/guides/angular.md` |
| NestJS | `~/.claude/guides/nestjs.md` |
| Python 3.10+ | `~/.claude/guides/python.md` |
| Flutter / Dart | `~/.claude/guides/flutter.md` |
| glab / GitLab API | `~/.claude/guides/glab-api.md` |
| Atlassian MCP v2 | `~/.claude/guides/atlassian-mcp.md` |

## Shared skill files

Read by several skills of the ticket flow. They are not skills themselves.

| File | Path |
|------|------|
| Ticket snapshot | `~/.claude/skills/_shared/ticket-snapshot.md` |
| Ticket flow | `~/.claude/skills/_shared/ticket-flow.md` |
| Ticket ID | `~/.claude/skills/_shared/ticket-id.md` |
| Output style | `~/.claude/skills/_shared/output-style.md` |
| Agent brief | `~/.claude/skills/_shared/agent-brief.md` |

## Helpful Links

- [component.gallery](https://component.gallery/) - catalog of UI components across design systems

## Requirements

- **VCS**: GitLab (`glab` CLI)
- **Atlassian MCP v2** (`https://mcp.atlassian.com/v2/mcp`, the claude.ai Atlassian connector): required for `atlassian-researcher`, `jira-create` and `jira-roast`. Other tools work without it.
- **Playwright MCP**: required for `/qa-test`, which also needs a QA section in the project's `CLAUDE.md`. Add it per project from the repo root, with `--secrets` set to a git-ignored dotenv file that holds only the test passwords and API keys, and its output directory outside any repo:

  ```bash
  claude mcp add -s local playwright -- npx -y @playwright/mcp@0.0.83 --isolated --caps=testing \
    --snapshot-mode none --image-responses omit --console-level error \
    --output-dir "$HOME/.cache/playwright-mcp" --secrets "$PWD/<secrets file>"
  ```
