# Jira Comment Format

The evidence comment on the QA sub-task. Post HTML with `contentFormat: "html"`. One comment per round, never an edit of an earlier round. A comment after the first lists only what changed since the last posted round: the lines re-tested with a new rating or new evidence. A carried line and a line the last posted comment already reports unchanged stay out. `/qa-post` builds the comment with `references/build-comment.py` and its `--baseline` option.

## Headings

The QA section's comment headings replace these defaults:

| Placeholder | Default |
| --- | --- |
| SETUP | Test Setup |
| CRITERIA | Acceptance Criteria |
| EVIDENCE | Evidence |
| ADDITIONAL | Additional Testing |
| AUTOMATED | Automated Tests |

## Evidence comment

Round 1 heads the first block `SETUP`. Round N heads it `SETUP #N`.

```html
<p><strong>SETUP</strong></p>
<p>Environment: Local<br>Account: ACCOUNT<br>Users: <code>owner@example.test</code> (Owner), <code>user@example.test</code> (User)</p>
<p><strong>CRITERIA</strong></p>
<ul>
  <li><p>PASS AC text, verbatim</p>
    <ul>
      <li><p>PASS sub-AC text</p></li>
      <li><p>UNSURE sub-AC text</p>
        <ul><li><p>INFO why</p></li></ul>
      </li>
    </ul>
  </li>
</ul>
<p><strong>EVIDENCE</strong></p>
<p>Caption that states what the image proves:</p>
<figure data-type="media-single" data-layout="align-start" data-width="60" data-width-type="percentage"><div data-type="media" data-media-type="file" data-id="FILE_ID" data-collection="COLLECTION" data-alt="r1-ac1-export-action.png"></div></figure>
<p>Caption:</p>
<pre><code>GET /api/items?page=2 → 200 OK</code></pre>
<p><strong>ADDITIONAL</strong></p>
<ul><li><p>PASS regression line</p></li></ul>
<p><strong>AUTOMATED</strong></p>
<ul><li><p>PASS <code>tests/api/items-export.spec.ts</code> - what it covers</p></li></ul>
```

Omit the AUTOMATED block when no spec was written.

## Issue comment

Only for an issue deferred to another ticket. One comment per issue, posted after the evidence comment.

```html
<p>Issue #1 - When CONDITION, WRONG BEHAVIOUR.</p>
<p>Steps to Reproduce</p>
<ol><li><p>Step</p></li><li><p>Observe WRONG BEHAVIOUR</p></li></ol>
<figure data-type="media-single" data-layout="align-start" data-width="60" data-width-type="percentage"><div data-type="media" data-media-type="file" data-id="FILE_ID" data-collection="COLLECTION" data-alt="r1-issue1.png"></div></figure>
<p>NOTE - where it does not reproduce</p>
<p>Deferred to <a href="TICKET_URL" data-card-appearance="inline"></a></p>
```

## Markers

Replace each marker with its emoji span:

| Marker | Span |
| --- | --- |
| PASS | `<span data-type="emoji" data-shortname=":white_check_mark:" data-emoji-id="2705" data-emoji-text="✅">✅</span>` |
| FAIL | `<span data-type="emoji" data-shortname=":x:" data-emoji-id="274c" data-emoji-text="❌">❌</span>` |
| UNSURE | `<span data-type="emoji" data-shortname=":question:" data-emoji-id="2753" data-emoji-text="❓">❓</span>` |
| INFO | `<span data-type="emoji" data-shortname=":info:" data-emoji-id="atlassian-info" data-emoji-text=":info:">:info:</span>` |

## Rules

- `FILE_ID` and `COLLECTION` come from the phase 1 upload. Never invent them.
- Image width: `60` for a modal or a page, `40` for a small crop such as a toast or a button.
- No @-mentions. No closing "please approve" line.
- Never post the Fingerprint block, the fingerprint command or file hashes. They stay in the local report for `/ready-check`.
- An `<li>` holds paragraphs and nested lists only. Close the list before a figure.
