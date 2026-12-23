# Evidence Rules

What `/qa-test` captures, and how.

## Data

- Local stack, the project's test account and its test users only.
- Never capture a screen that shows production data, a production clone, or real customer or personal data. Use test data, or leave the line ❓ with a note.
- Never record request headers, cookies, tokens, API keys or passwords. Quote response bodies only for the fields the AC names.

## Screenshots

- Crop to the element that proves the AC: the modal, the toast, the table row, the button bar. Take a full page only when the layout itself is the AC.
- One claim per screenshot. Its caption states what it proves: "Export action absent for the User role", not "Users page".
- A negative AC needs its control: the element present for the allowed user, then absent for the denied one.
- Transient UI such as a toast: `browser_wait_for` its text, then capture at once.
- Read every PNG back. Retake a blank frame, a loading spinner, a half-open dropdown or the wrong element.

## Requests

Text, never a screenshot of DevTools. One line per call:

```text
GET /api/items/<id>/state → 200 OK
PATCH /api/items/<id>/fields/<id> → 403 Forbidden
```

An access AC pairs the allowed call with the denied one.

## Queries

The `SELECT` and only the rows and columns the AC needs, in a code block. Evidence queries are read-only.

## Logs

Only the lines that prove the claim, in a `text` block, with their timestamps. Cut tokens, keys and personal data from them.

## Setup

Setup goes through the UI or API, as the matching user or the QA section's setup user. A setup neither can make goes through the database command. Either way its ledger row comes first.
