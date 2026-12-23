# Ticket Snapshot

Shared by `git-start`, `code-check`, `qa-test`, `mr-create`, `qa-deploy` and `qa-post`. The ticket is fetched once and written to a file. Every later step reads the file, so a workflow of five skills makes one full fetch instead of five.

## Location

`<repo root>/.claude/scratch/<TICKET>/ticket.md`. `<TICKET>` is the ticket the branch belongs to. When that ticket is a sub-task, the snapshot holds its parent story, and the sub-task is listed under Sub-tasks.

## Format

```markdown
# PROJ-1234 - <summary>

| Field | Value |
| --- | --- |
| Type | Story |
| Status | In Progress |
| Jira updated | 2026-12-09T09:14:02.000+0000 |
| Fetched | 2026-12-09 10:02 |
| Parent | PROJ-1200 |
| Site | https://example.atlassian.net |

## Acceptance Criteria

<verbatim from the description, sub-bullets included>

## Dev Notes

<verbatim, or none>

## Sub-tasks

- PROJ-1240 - QA Test - <summary> - To Do

## Comments

- <author>, <date>: <body, verbatim>

## Linked tickets

- PROJ-1300 - <summary> - blocks

## Remote links

- <title> - <URL>
```

Never merge, reword or drop an acceptance criterion. Keep every comment body in full: agreed behaviour often lives there.

## Load

1. No file: fetch and write it.
2. File present: `getJiraIssue` with `fields: ["updated"]` and `fieldsByKeys: true`, and compare `issues.nodes[0].fields.updated` with the `Jira updated` row. Equal: use the file. Different: fetch and rewrite it.
3. No Atlassian MCP: use the file as it is. No file either: skip the step that needs the ticket and say so.

## Fetch

Read `~/.claude/guides/atlassian-mcp.md`. One `getJiraIssue` call with `view: "evidence"` gives the fields, the sub-tasks and the links. `listJiraIssueComments` gives the comment bodies. The `Site` row is the origin of the issue's `webUrl`. Remote links have no tool of their own: `discover` the operation that lists an issue's remote links once, then `executeRead` it, and write each link's title and URL.

## Finding the QA sub-task

A match in the file's Sub-tasks list is final: a sub-task, once created, stays, so a step that finds its QA sub-task there makes no Jira call. Only an absence goes stale. The QA sub-task is created after the story moves to In Review, and creating it does not always change the story's `Jira updated`, so the Load comparison accepts an old file that lacks it. With no match in the file, read `~/.claude/guides/atlassian-mcp.md` and look the sub-task up in Jira:

1. Read the story with `getJiraIssue`, `fields: ["summary", "status", "subtasks"]` and `fieldsByKeys: true`: a direct read of the issue. Also call `searchJiraIssuesUsingJql` with `parent = <story key>` and fields `summary` and `status`: the search index can lag behind a sub-task created seconds ago. Union both results by key.
2. Match the union against the project's sub-task rule.
3. No match and the story's status is In Review or later: the sub-task may be minutes old. Wait 20 seconds and repeat step 1, up to three more times, before concluding it does not exist. A story that is not In Review yet: no wait.
4. Replace the Sub-tasks list of the file with what Jira returned, in the file's format.

A step that needs more than the file holds, such as an epic or a Confluence page, fetches that part itself and leaves the file as it is.
