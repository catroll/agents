# `git add <file>` in a workspace shared with another session stages their hunk too, and HEAD can move between staging and commit

## Trigger

A file you must touch (weekly log, shared index, generated inventory) already has
uncommitted edits you did not write — `git diff -- <file>` shows hunks about
another project — and the same shared branch is being committed to by a parallel
agent session.

## What happened (2026-12-10)

Recording one line in `work/2026/Q4/12/202612-07-13.md` for the new
`projects/052-web-md` idea: `git diff` on that file showed a second hunk (netscan
grouping notes) written by a parallel session in the same minutes. Staging the
file would have committed their half-finished work under my message.

Two further traps fired in the same commit:

- `git commit -- projects/052-web-md projects/README.md -q -F - <<EOF` — options
  after the `--` separator are **pathspecs**, not flags: `error: 路径规格 '-q' 未匹配任何 Git
  已知文件`. Nothing was committed, but the chained `git log --oneline -1` still
  printed the previous commit, which reads like success at a glance.
- Between `git apply --cached` and `git commit`, the parallel session committed
  `c855711e8` to the same file. HEAD changed under the staged patch; it happened
  to still apply (hunk context matched), but nothing guarantees that.

## The check that catches it next time

1. **`git diff -- <shared file>` before staging.** More than one hunk or an
   unexpected `@@ -NNN` range means shared: split it, do not `git add` it.
2. **Stage only your hunk:** write `header + hunk` to a patch file and
   `git apply --cached --check <patch> && git apply --cached <patch>`. Verify with
   `git diff --cached -- <file>` that exactly your lines are staged.
3. **Options before pathspecs:** `git commit -q -F - -- <paths>`. After `--`, every
   argument is a path, and a failed commit still leaves `git log -1` showing the
   previous commit — confirm with `git show --stat HEAD`.
4. **Re-check HEAD after staging** if the branch is shared
   (`git log --oneline -1`, compare with the commit you staged against). A moved
   HEAD means re-verify `git diff --cached` still describes your change.

Negative result worth keeping: the parallel commit did not swallow my line, and
the leftover in the worktree afterwards was theirs, not a half-commit of mine —
`git diff` on the file after committing showed only their netscan edit, which is
the correct end state.
