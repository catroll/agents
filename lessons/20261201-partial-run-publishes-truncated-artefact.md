# A partial run (`--limit`, `--sample`) writes the full artefact anyway

## Trigger

- A CLI has a debug flag that shrinks its input (`--limit N`, `--sample`,
  `--from-file`), and the same function also writes the artefact other people
  read (published JSON, feed, static page, DB dump).
- After a debugging run the published file is suspiciously small, has an old
  `updated_at`, or the upstream dataset shrank.

## What happened (2026-12-01, llmbench)

`llmbench.collector.run()` always ended with
`write_json(models, json_out or config.json_path())`, so
`python -m llmbench.collector --from-file public/data/models.json --limit 20`
stored 20 rows in the DB *and* replaced the tracked 771-model
`public/data/models.json` (263 KB → 10 KB). Nothing failed; the command printed
`stored 20 models ... in 21 ms` and exited 0. The truncation was only noticed
because the next step loaded the file and got 20 models.

## The rule

Separate "compute a result" from "publish it". A flag that makes the input a
subset must not leave the publishing step in the same unconditional path.

- Publish only on an explicit argument: `if json_out: write_json(...)`.
- Or make the partial path refuse to publish: `--limit` requires `--dry-run` or
  `--out`, otherwise exit with an error.
- Keep the two runs distinguishable afterwards (the DB path and the published
  path should not be the same default in both modes).

## Catch it

- Read the writer: `grep -n "write\|commit\|rsync\|open(.*w" <entry module>` and
  ask which variable decides its target *and* whether it runs conditionally.
- After any debugging run, check the artefact's size or count against a known
  baseline (`git status --short` on a tracked file, `wc -c`, a row count).
- A tracked file modified by a debug command is the loudest signal; if it is
  tracked, `git diff --stat` shows the shrink immediately.

Restore is cheap while the artefact is tracked (`git checkout -- <path>`); if it
is not tracked, the previous snapshot is gone — which is why the published
artefact should be either tracked or appended to a snapshot table, not
overwritten in place.

**Related.** `eqr-task project show ST` (a test switch that missed a self-uploading step; on the board) — the
same family: a switch that only covers the step you were thinking of.
