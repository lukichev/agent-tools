# Atlassian MCP v2 Reference

Shared by `atlassian-researcher`, `jira-create`, `jira-roast`, `mr-create`, `mr-status-check` and `qa-test`. Every Jira and Confluence call goes through the Atlassian Rovo MCP v2 server, `https://mcp.atlassian.com/v2/mcp`.

## Tool names

A server added by hand under the name `atlassian` exposes the tools as `mcp__atlassian__<tool>`. The claude.ai Atlassian connector exposes the same tools as `mcp__claude_ai_Atlassian_MCP__<tool>`, or under a UUID prefix in the desktop app. When both are listed, use `mcp__atlassian__`: it is the copy in regular use. Turn the claude.ai connector off in its settings, so the tool list and the session context hold one copy. When only one is listed, use its prefix.

The tools can be deferred. Load the ones you need in one `ToolSearch` call: `select:<prefix>getJiraIssue,<prefix>executeRead`.

## Three layers

| Layer | Use |
| --- | --- |
| Primary tools | Call them directly: `getJiraIssue`, `listJiraIssueComments`, `searchJiraIssuesUsingJql`, `createJiraIssue`, `editJiraIssue`, `transitionJiraIssue`, `addOrEditJiraIssueComment`, `search`, `searchConfluence`, `getConfluenceContent`, `atlassianUserInfo`, `getAccessibleAtlassianResources` |
| `discover` | Describe the goal to find an operation that has no primary tool. The result gives the exact `name`, its `inputs` and the execute tool to use |
| `executeRead`, `executeWrite`, `executeDestructive` | Run a discovered operation with `{ name, cloudId, inputs }`. The tool matches the operation's risk tier |

Never guess an operation name. Take it from the tool list or from a `discover` result. Never `discover` an operation that is a primary tool.

## cloudId

Call `getAccessibleAtlassianResources` once and keep the `cloudId`. Pass it on every call. On an execute call it is a top-level argument beside `name` and `inputs`, never a key inside `inputs`.

## Reading an issue

- `getJiraIssue` defaults to the compact view, which omits custom fields. `view: "evidence"` adds custom fields and issue links. Custom field values sit under `fields.customFields`.
- `getJiraIssue` returns the comment count, never the bodies. Read comments with `listJiraIssueComments`.
- `responseFields` (dot paths) trims a large response to the fields you name.
- Your own `accountId` comes from `atlassianUserInfo`.

## Errors

- A tool error: retry once with corrected input.
- A missing operation: run `discover` again with other keywords.
- An auth error: call `getAccessibleAtlassianResources` to trigger re-auth, then retry.
