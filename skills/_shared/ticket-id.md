# Ticket ID

Shared by every skill that needs the ticket of the work.

A ticket ID matches `[A-Z][A-Z0-9]+-[0-9]+`. Take the first that exists:

1. The skill's argument.
2. The branch name (for a skill about a merge request: its source branch, then title, then description).
3. A ticket the user named for this task in the conversation.

None: ask with `AskUserQuestion`, unless the skill says to go on without one.

`/session-name` swaps 2 and 3: the session is named for what the conversation is about.
