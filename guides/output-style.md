# Output Style

One shape for the summary a skill prints at the end of its run, so every skill reads the same. Print it as plain markdown, never inside a code fence. The summary uses words for results and no icons. Files that other skills or scripts parse keep their own formats, icons included: the QA report, `deploy.md`, the Jira comments, the AC Coverage and Debug Artifacts blocks and the JSON block of `/mr-status-check`.

## Shape

```markdown
## <Skill name> - <ticket or subject>[, round N]

3 passed, 1 partial

| <Check> | Result | Detail |
| --- | --- | --- |
| <name> | passed | <at most 12 words> |

- **<Key>:** <value>

**Needs you:**
- <one decision per bullet>

Next: <next step>
```

## Rules

- **Heading:** `## ` + the skill's name in title case (`Code Check`, `QA Test`) + ` - ` + the ticket ID or the subject. A round adds `, round N`.
- **Status line:** the count of each result the table uses, in the order passed, partial, failed, unverified, skipped, separated by commas: `3 passed, 1 failed`. Leave out a zero count. When every row passed, write `All <n> passed`. A parenthesised note may follow. A summary with no table has none.
- **Table:** one row per check or step. The first column names the row and takes the name of what the rows are (Check, Step, Service, Gate). The second holds one result word, and may add up to three words after it. The third holds at most 12 words. A report on many items of one kind (MRs, branches) may keep its own columns: the heading, the status line and the next step stay.
- **Facts** that are not results (a report path, an MR or comment URL, a count) are bullets of the form `- **Key:** value` under the table, so each renders on its own line. Leave out a line with nothing to say.
- **`**Needs you:**`** appears only when a decision waits for the user, one bullet per decision.
- **Next step:** the last line, starting with `Next:`. Alternatives are joined by `OR`. The last stage of a flow says `Done: <what is now true>`.
- **No prose paragraphs.** Detail that needs a sentence goes in the skill's report file, or in the review text printed before the summary.
- **Paths** in backticks, relative to the repo root.

## Results

| Word | Meaning | In a parsed file |
| --- | --- | --- |
| `passed` | done, passed, verified | ✅ |
| `partial` | partial, or needs a look, not blocking | ⚠️ |
| **FAILED** | failed or blocking | ❌ |
| `unverified` | not verified | ❓ |
| `skipped` | skipped or not applicable | ⏭️ |

**FAILED** is bold and in capitals, so the row that needs attention stands out. Every other word is plain text in the table. A note on a row is a `- **Note:**` bullet under the table, never a result.

A `gate.sh` line maps as `PASS` passed, `ASK` unverified, `FAIL` **FAILED**, and `INFO` a Note bullet.
