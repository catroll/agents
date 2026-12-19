# A task list read before other work is stale: re-read `--open` in the same minute as `eqr-task add`

## Signal

2026-12-16, Contact board. `eqr-task list --open --project CT` was read at 00:33
and showed one open task. At 00:39 a sibling session created `CT-14` for the
phone-comparison key. At 00:56 the same request (`号码归一化：去国家码口径统一`)
was filed as a fresh task: the board then held `CT-15`, a duplicate of `CT-14`.
It cost a key, a `PATCH {"status":"dropped"}` through the HTTP API (the CLI's
`update` has only `--done`/`--reopen`, no `--status`), a correction comment on
`CT-12`, a roadmap line to fix, and a duplicate entry in the week note.

Nothing about the read was broken: the command was right, the answer was right
at the time, and no file changed. A sibling session simply inscribed a task
into the same board between the read and the write — the "list" surface is
shared and append-only, so a stale read cannot see it.

## Cause

The board is a second writer's medium. Reading it once at the start of an
investigation and then writing from that mental model is the same failure as
building a cleanup plan from an hour-old database read: the inputs moved, the
plan did not.

## Rule

- Treat `eqr-task list --open --project <X>` as an input to the `add`, not as
  background: run it again, in the same command chain or the same step, right
  before filing anything. A task created between the two reads is the failure
  mode to design against, and 20 minutes is enough.
- Search the board with the feature's own nouns before adding:
  `eqr-task search "<keyword>"` catches a sibling's differently-worded duplicate
  that `--open` alone would still show but that a skimmed list misses.
- The duplicate is expensive to undo: comment first, correct the task that
  pointed at it, then drop it with the API (`PATCH .../tasks/{id}`,
  `{"status":"dropped"}`) so it leaves the planned-work count. Do not mark a
  duplicate `done`.
- When a body (roadmap, description) is rewritten from a snapshot, that snapshot
  is a second staleness trap — see
  `20261216-project-body-snapshot-reverts-own-edit.md`.

## Negative result

`eqr-task list --open` was correct and complete; there was no bug in the
client, the token or the project filter. Also: `update` has no `--status`, so a
"drop" is one HTTP call, not one CLI call — the skill's failure table lists
`dropped` as a status, but the CLI surface does not expose it.
