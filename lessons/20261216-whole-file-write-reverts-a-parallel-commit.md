# Rewriting a file wholesale from a copy read earlier reverts a parallel session's commit

**Signal.** The `write` tool replaced a package's `push.py`, `mapping.py` and
tests with the copy the session had read at the start of its turn. Another
session had committed `feat(contacts): keep handset books independent` to those
same files in between, so the rewrite silently reverted a committed feature:
its tests then failed with `TypeError: push_snapshot() got an unexpected
keyword argument 'group'`. `git status` had been clean at the start of the
turn and was clean again afterwards, because the lost work was **committed**,
not uncommitted.

**Check.** Before a whole-file `write` (or any patch built from an in-context
copy), ask git about that path:

```sh
git log --oneline -3 -- path/to/file.py      # HEAD moved under me?
git diff HEAD --stat -- path/                # my copy vs what is on disk
wc -l path/to/file.py                        # line count differs from my copy
```

A divergence means someone else owns part of that file now: read it, and edit
it with targeted hunks instead of writing your version over theirs.

**Fix pattern.** `git checkout HEAD -- <paths>` to restore the committed state,
re-read it in full, then re-apply your change as small edits on top — keeping
the other session's behavior (in the incident: the per-handset adoption rule
and the per-handset group) rather than re-implementing it. Re-run their tests
as well as yours: they are the specification you nearly deleted.

**Negative result.** `git status` clean is not evidence a file is untouched;
only `git log -- <path>` (or a diff against HEAD) is. The same blindness
applies to `git commit -- <paths>`: HEAD can move between the edit and the
commit, and the push that follows carries both.

**Related.** `20261118-shared-file-concurrent-rewrite.md` (the same class of
loss through `str.replace` on a shared index) and `20261209-shared-dir-attribution.md`.
