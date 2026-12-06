# A pruner deletes everything a generator stops emitting — including foreign files

Date: 2026-12-05

## Signal

After excluding a directory from a generator, the next incremental build logged
`build outputs: 9319 pages, 48 stale removed` and `git status` showed tracked
pages deleted under that directory:

```text
remove stale output: docs/uwsgi/index.html
 D build/docs/uwsgi/index.html
```

## Cause

The generator had registered **every** file it walked past — not only the ones
it created — in its output manifest (`.build-manifest.json` here). The build
then prunes `previous_outputs - current_outputs`. Dropping a directory from the
generator therefore marks every real file in it as retired, and the pruner only
refuses paths outside the build root, not foreign or tracked content inside it.

A cold start hides the bug: the no-manifest fallback only scans the generator's
own trees, so a fresh checkout never reproduces it. The destructive path is the
incremental build, which is the one that runs every time.

## Check

Before narrowing an output set, inspect what the last run claimed, and diff the
working tree immediately after the first build with the change:

```sh
python3 -c "import json;d=json.load(open('BUILD/.build-manifest.json'));print(sum(p.startswith('DIR/') for p in d['outputs']))"
git status --short BUILD/   # deletions here are not intended
```

## Fix

Restore first (`git checkout -- <dir>`, plus the server copy for untracked
files), then delete only what should go, matched by exact content rather than
by path prefix. Confirm the corrected build's manifest no longer lists those
paths, so the next run is a no-op. If a deploy has no `--delete`, the same
cleanup has to be repeated on the target.

## Related

Incident: `staticize/docs/lessons/20261205-gen404-prune-deleted-docs.md`.
