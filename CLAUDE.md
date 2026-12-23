# agent-tools

Reusable Claude Code agents, skills and guides. Symlinked into a project's `.claude/` folder and globally into `~/.claude/`.

## Structure

- `agents/` - code-reviewer, atlassian-researcher, claude-optimiser
- `skills/` - `git-` prefix for git, `mr-` prefix for merge requests. `skills/synced/` holds skills synced from claude.ai and stays out of git
- `skills/_shared/` - files that several skills read: ticket ID, ticket snapshot, ticket flow, agent brief, output style. It holds no skill of its own
- `guides/` - code style guides (Angular 21, NestJS, Python 3.10+, Flutter/Dart), the `glab` API guide and the Atlassian MCP v2 guide. Point at a guide from a project `CLAUDE.md`, never `@import` it: an import loads the full guide every session

## Writing style

A skill or agent that writes prose for a human states only the limits of its artifact, such as a word cap or a section structure. Each agent carries one line on report shape, because a subagent does not inherit the session output style.

## Rules

- **Project-agnostic.** No hard-coded project names, repo paths, team conventions or domain logic. Read the target project's `CLAUDE.md` at runtime. A project-specific skill lives in that project's `.claude/skills/`.
- A skill that delegates to an agent stays under 15 body lines.
- Agent description examples use one verb: "I'll use the [agent] agent to...".
- VCS is GitLab (`glab` CLI).
