# A fast-forward merge in a shared checkout stops on another session's uncommitted edits

**Signal.** `git merge --ff-only <branch>` in a checkout another session also
uses aborts with

```
error: Your local changes to the following files would be overwritten by merge:
	<file>
```

while `git status --short` shows those files modified and you did not touch
them. The branch itself is clean and one commit ahead; only the checkout's
working tree blocks the merge.

**Check.** Before treating the edits as yours to clear:

```sh
git -C <checkout> status --short
git -C <checkout> diff -- <file>       # whose change is this?
git -C <checkout> log -1 --oneline
```

If the hunk targets a different function or task than yours (here
`findExisting`/partial-date encoding against my `mergeUniquePhones`), a live
session is mid-edit. `git status` changing between two reads minutes apart
(new files appearing) confirms it.

**Rule.** Never clear the way by touching the other session's work: no
`git stash`, `git checkout -- <file>`, `git add`, `git commit`, or `git merge
--no-verify`. Keep your verified change as a commit on a worktree branch
(`enter_worktree` isolates your edits from the shared checkout), record the
merge as the remaining step on the task board with the exact blocker, and
merge once the other session commits. Re-check `git status` in the main
checkout immediately before retrying; the block clears only when their work is
committed or reverted by them.

**Negative result.** `git rebase master` from the linked worktree succeeds even
while the main checkout is dirty — but that does not unblock the merge, because
the branch is still rebased onto a `master` that does not contain their
in-flight change. Rebase early, merge late; the merge is the only step that
waits on the other session.

**Measured.** 2026-12-16, contact repo: branch `phone-key-dedup` (`360133f`,
rebased onto `88e7175`); `git merge --ff-only phone-key-dedup` in
`~/Projects/Mine/contact` aborted listing
`backend/internal/service/import_service.go`; a later `git status` also showed
`vcard.go`, `vcard_test.go`, `import_match_test.go` — another session's CT-12
work. Left unmerged, recorded on CT-14 with the `blocked` label.
