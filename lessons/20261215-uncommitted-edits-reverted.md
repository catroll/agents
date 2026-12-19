# A concurrent commit in a shared worktree can revert the file you just edited

**Signal.** A test that passed minutes earlier now fails with an "attribute
missing" error in a file you wrote (`AttributeError: 'App' object has no
attribute 'admin'` in `juanshui/src/juanshui/http.py`), while `git status` shows
the file clean. The working copy is back at HEAD: another session sharing the
checkout committed or checked out over your uncommitted edit.

**Check.** In a shared worktree, after any other commit or any unexplained test
flip:

```sh
git diff -- <last-edited-file>        # empty means the edit is gone
git log -1 --format='%h %ci %s' -- <last-edited-file>
```

A file whose last commit is newer than your edit, with no diff, was reverted —
this is not a logic bug. Re-running the test cannot fix it.

**Fix.** Commit each verified slice immediately (`git add <explicit paths>` then
`git commit`); do not leave a large dirty tree while investigating. When a file
was reverted, re-apply the change, re-run the tests, and commit at once. An
editor save is not durable in a shared checkout.

**Negative result.** Re-reading the file before editing is not enough; the
revert can land between the read and the write. Only `git diff` after the write,
or a passing test run, proves the change is still there.

**Project record.** juanshui's copy of this incident, with the concrete files
and test error: `juanshui/docs/lessons/20261215-shared-worktree-revert.md`.
