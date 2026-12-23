# QA Report Template

`/qa-test` writes this to `.claude/scratch/<TICKET>/qa/report.md`. The `/git-publish` gate, `/ready-check`, `/mr-create` and `/qa-post` read the ratings, the `ℹ️ Accepted:` notes and the Fingerprint block, so keep those shapes exact. Omit Automated Tests and Issues when empty. A line carried from an earlier round keeps its rating and evidence and gets a `ℹ️ Carried from round N` note.

````markdown
# QA - PROJ-1234 - <story summary>

| Field | Value |
| --- | --- |
| Round | 1 |
| Date | 2026-10-15 14:02 |
| Environment | Local |
| Account | <account name or ID> |
| Users | `owner@example.test` (Owner), `user@example.test` (User) |
| QA sub-task | PROJ-1240 |
| Posted | no |

## Acceptance Criteria

- ✅ <AC 1, verbatim>
  - ✅ <sub-AC, verbatim>
  - ❓ <sub-AC, verbatim>
    - ℹ️ <why it cannot be verified, or what makes it ambiguous>
    - ℹ️ Accepted: <rungs tried and why each failed; why QA cannot check it either>
- ❌ <AC 2, verbatim> - see Issue #1
- ✅ <AC 3, verbatim>
  - ℹ️ Carried from round 1: its files are unchanged

## Evidence

<Caption that states what the image proves>:

![](r1-ac1-export-action.png)

<Caption>:

```text
GET /api/items?page=2 → 200 OK
```

## Additional Testing

- ✅ <regression line>

## Automated Tests

- ✅ `tests/api/items-export.spec.ts` - <what it covers>

## Issues

### Issue #1 - When <condition>, <wrong behaviour>

Steps to Reproduce

1. <step>
2. Observe <wrong behaviour>

![](r1-issue1.png)

NOTE - <where it does not reproduce, such as another role>

Cause: `<file>:<line>` - <one sentence>

## Fingerprint

```text
$ sh ~/.claude/skills/qa-test/references/fingerprint.sh main '<excludes>'
<output of that command>
```
````
