# A `project show --json` read before your own write reverts that write when reused

## Signal

2026-12-16, Contact project roadmap. Three body writes happened in a row:

1. `project show CT --json` → `proj4.json`; edit the 待办 list and the delivered
   line; `project update --roadmap-file roadmap4.md`. Good state.
2. Next step reused the same `proj4.json` (read *before* step 1) to fix a
   different line, and wrote `roadmap5.md`. The delivered line that step 1 had
   corrected silently went back to naming `CT-15` — a task that had just been
   dropped.
3. A fresh `project show --json` → `proj5.json` was required to see the revert
   and repair it.

`project update` replaces the whole body, so a pre-write snapshot is not "the
current text plus my edit" — it is the old text, and everything the previous
write changed is undone. The command reports `updated CT Contact (roadmap)` in
both cases, so success output never distinguishes a fix from a revert.

## Cause

The body is replaced wholesale, the diff is invisible in the CLI's success
line, and the edit scripts kept a single JSON snapshot for the whole sequence
because it looked like a cache. Same class as `20261216-live-rows-changed-since-the-plan.md`:
the input moved between the plan and the write.

## Rule

- One read per write. After any `project update` / `lesson update` / task
  `--desc`, re-read the body (`project show --json`) before the next edit; never
  edit twice from one snapshot.
- Assert the line you are changing, and assert that the *other* lines you
  changed earlier still say what you set: `assert 'CT-15' not in rm`. A whole-
  body replace needs a post-condition, not just success.
- Keep a body edit and its verification in one step, so the read-write window
  cannot contain another session's edit either (`project update` is
  last-write-wins across sessions).

## Negative result

`eqr-task project show --json` returns all three bodies in full; no caching, no
truncation, and its output was correct each time it was read. The stale JSON was
the only wrong input.
