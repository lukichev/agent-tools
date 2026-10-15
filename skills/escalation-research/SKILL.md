---
name: escalation-research
description: Research an escalation or issue ticket, find related historical tickets and Confluence docs, and surface investigation recommendations and tickets to link. Use when the user mentions an escalation, a customer issue, or wants deep investigation of a complex ticket with historical context.
argument-hint: "<ticket ID, e.g. PROJ-1234>"
context: fork
agent: atlassian-researcher
disable-model-invocation: false
---

# Escalation Research

Escalation mode. Investigate: $ARGUMENTS
Research date: !`date +%Y-%m-%d`

Gather ticket context, search historical tickets, check recent releases, search the codebase when relevant, and produce the structured report with recommendations and tickets to link.

Output contract:
- Open with the verdict: the root cause or the leading hypothesis, in at most 2 sentences.
- Label every claim **Verified** (name the log line, code path, query result or ticket behind it) or **Hypothesis**.
- Give at most one SQL query unless the user asks for more. Add a second only when code evidence shows the first can be wrong, and label it `check`.
- End with a paste-ready CS note. Target 5 lines or fewer; go longer only when the facts need it.
