# Jira Comment Format

The deploy comment on the QA sub-task. Post HTML with `contentFormat: "html"`. One new comment per deploy, never an edit.

The Deploy section's comment heading replaces the default heading `Deploy`.

```html
<p><strong>Deploy</strong></p>
<p>Environment: <a href="ENV_URL">ENV_NAME</a><br>Commit: <code>SHA10</code><br>Pipeline: <a href="PIPELINE_URL">#PIPELINE_ID</a></p>
<ul>
  <li><p>PASS SERVICE deployed to ENV_NAME - <a href="JOB_URL">JOB_NAME</a></p>
    <ul><li><p>PASS Database migrations ran</p></li></ul>
  </li>
  <li><p>PASS SERVICE deployed to ENV_NAME - <a href="JOB_URL">JOB_NAME</a></p></li>
  <li><p>PASS ENV_NAME is up on the new build</p></li>
</ul>
<p><strong>Evidence</strong></p>
<pre><code>marker lines from the job logs, a few per service
health check before → after</code></pre>
```

## Markers

| Marker | Span |
| --- | --- |
| PASS | `<span data-type="emoji" data-shortname=":white_check_mark:" data-emoji-id="2705" data-emoji-text="✅">✅</span>` |

## Rules

- The comment holds ✅ lines only. A deploy with a ❌ is never posted.
- The migration sub-line appears only under a migrating service.
- Evidence stays under 15 lines. Quote the trace, never retype it.
- No @-mentions, no branch name, no merge request link, no closing "please approve" line.
- An `<li>` holds paragraphs and nested lists only.
