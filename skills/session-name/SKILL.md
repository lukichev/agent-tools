---
name: session-name
description: Compose the session name in the `[TICKET-123] Brief description` format from the branch, the ticket the user named or the task, copy the full `/rename` line to the clipboard and print it once. Use when the user asks for a `/rename`, a session name, or says "name this session", "rename the thread", "give me the rename line".
argument-hint: "<ticket ID or hint (optional)>"
allowed-tools: Bash
---

# Session Name

Claude cannot run `/rename`. This skill prepares the line so the user pastes it and presses Enter.

Branch: !`git branch --show-current 2>/dev/null || echo "(not a git repo)"`
Hint: $ARGUMENTS

## Steps

1. Pick the ticket ID, first match wins: the hint above, a ticket the user named in this conversation, the ticket pattern (`[A-Z]+-[0-9]+`) in the branch name. Without one, use only the description.
2. Write the description: 3 to 6 words that name the task, not the outcome. Use the conversation, not the branch, as the source: a branch says which ticket, the conversation says what this session does about it.
3. Copy the line without a trailing newline, so the pasted line waits for Enter:
   ```bash
   printf '/rename %s' '[TICKET-123] Brief description' | pbcopy
   ```
   On Linux use `xclip -selection clipboard` or `wl-copy` in place of `pbcopy`.
4. Print the line once in a code block and say it is on the clipboard. Nothing else.

**Example**
Branch `DOC-1234-fix-fax-retry`, session about a flaky retry test:
```
/rename [DOC-1234] Fix flaky fax retry test
```

Escalation, no branch ticket, user named ESC-2148:
```
/rename [ESC-2148] SSO 403 Nyman Turkish
```

No ticket anywhere:
```
/rename Vitest config cleanup
```
