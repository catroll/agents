# A create command's key is the only key: guessing the next number closed an unrelated task

Trigger: `eqr-task add …` prints `created WN-42`, then the next command runs
`eqr-task done WN-42`/`WN-41` from an assumed sequence, or any create-then-update
flow where the key was inferred instead of copied from the output.

## What happened

Adding a task to the Info Panel board printed `created IP-17`, but the follow-up
`done` used `IP-16` — the number I expected — and closed a two-day-old task
("中转站 token 24 小时过期…无站外告警") that had its own completion criteria and
comments. The board accepted it silently: `done` only needs an existing key.

## The rule

- Use the key the create command printed, verbatim. Keys are per-project and grow
  with imports, drafts and other agents, so the next number is not knowable.
- Before closing, `eqr-task show <key>` and read the title: does it name the work
  just finished? A title mismatch is the cheapest bug detector on the board.
- A wrong close is recoverable (`update --reopen`) but leaves the audit trail
  confusing; add a comment saying what happened instead of quietly reopening.
- The same shape applies to issue trackers and any create/update CLI: copy the
  identifier from the command's output, never re-derive it.

## Evidence

`eqr-task add --project IP …` → `created IP-17`; `eqr-task done IP-16` → closed a
P2 backlog item with two comments; `eqr-task update IP-16 --reopen` restored it,
and the note records the mistake and the remaining verification.
