# Ticket Flow

The order of the skills for one ticket, and why. Each skill's summary names its own next step; this guide holds the whole picture.

```
/git-start → implement → /code-check → /qa-test → /git-publish → /qa-post → /qa-deploy
```

| Stage | Skill | Needs | Leaves |
| --- | --- | --- | --- |
| Start | `/git-start` | a ticket ID | the branch, `.claude/scratch/<TICKET>/ticket.md`, an approved plan |
| Implement | none | the plan | the change in the working tree, uncommitted |
| Review | `/code-check` | the change | a review record under the git common dir (`code-review/<branch>.md`), AC and debug findings |
| QA | `/qa-test` | a current review | `.claude/scratch/<TICKET>/qa/report.md` with its fingerprint |
| Publish | `/git-publish` | QA and review current for the tree | the commit, the MR, the Slack post, the deploy builds |
| Post | `/qa-post` | the QA report and the QA sub-task | the comment on the QA sub-task |
| Deploy | `/qa-deploy` | the pushed MR | `.claude/scratch/<TICKET>/qa/deploy.md` and a comment |

## Rules

- Review comes before QA. A review fix changes the code and makes QA stale, so QA runs once on the final code.
- A code change after a stage makes that stage stale: the gate compares the tree with the review record and the QA fingerprint. After a QA ❌: fix, run `/code-check` (it reviews only the delta), then `/qa-test` (a later round re-tests only the lines the change touches).
- Never commit before `/qa-test` verifies the work. `/git-publish` commits.
- `/ready-check` is optional: it prints the gate that `/git-publish` runs as its first step.
- `/qa-post` and `/qa-deploy` need the QA sub-task, which appears after the story moves to In Review.
