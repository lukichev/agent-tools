# glab and GitLab API Reference

Shared by every skill that calls `glab`. Ignore an item here and the result is wrong. `glab` is not `gh`.

## Command and flag limits

| Limit | What to do instead |
| --- | --- |
| `--jq` is unsupported and returns empty | Pipe raw JSON to `python3` (see below) |
| `glab mr diff <IID>` has no `--name-only` | Take the file list from the diffs API |
| Default page size is 20, so a busy MR truncates without an error | Add `per_page=100` to every list endpoint |

## Fields that need a query parameter

`rebase_in_progress` is omitted unless `?include_rebase_in_progress=true` is in the query string. Without it the field reads `null`, never `false`, so a poll reports success at once.

In a poll loop, stop on an HTTP 4xx. Treat only network errors and empty output as "still in progress".

## Discussions carry activity entries

GitLab returns activity entries as discussions: "changed the description", "added 1 commit". Drop every note where `system == true` before you count or display anything. An MR can consist entirely of these.

## Mergeability is cached in list responses

`glab mr list` returns cached mergeability. It often reports `detailed_merge_status: "unchecked"` with a meaningless `has_conflicts: false`. Never decide from those values.

To force GitLab's lazy recompute, call the single-MR GET endpoint and poll until the status leaves `unchecked` and `checking`:

```bash
while :; do
  dms=$(glab api "projects/:fullpath/merge_requests/<iid>" \
    | python3 -c "import json,sys;print(json.load(sys.stdin)['detailed_merge_status'])")
  [ "$dms" != unchecked ] && [ "$dms" != checking ] && break
  sleep 3
done
```

Decide from `detailed_merge_status`, not `has_conflicts`:

| Value | Meaning |
| --- | --- |
| `conflict`, or `merge_status: "cannot_be_merged"` | A local worktree rebase is required. Server-side rebase fails. |
| `need_rebase` | Behind the target. Server-side rebase is safe. |
| Clean states | Server-side rebase is safe. |

## Inline comments need the Discussions API

The `-f` form fields of `glab api` do not nest the `position` object, so the comment posts as a general MR comment. Send the JSON body to the Discussions API with `glab api --input - --header "Content-Type: application/json"`, then confirm `notes[0].type` is `DiffNote`.

## Parse JSON with python3, never jq

A description with raw control characters makes `jq` fail with "Invalid string: control characters ... must be escaped" and return empty output. A poll loop then reads an empty `rebase_in_progress` and reports a false "done".

Parse every `glab` response with `python3` and `strict=False`:

```bash
glab api "projects/:fullpath/merge_requests/<iid>?include_rebase_in_progress=true" \
  | python3 -c "import json,sys;d=json.load(sys.stdin,strict=False);print(d.get('rebase_in_progress'),d.get('merge_error'),d['sha'])"
```
