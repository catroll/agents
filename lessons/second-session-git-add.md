# A second agent session in the same working tree can commit your files

**Signal.** Files you edited minutes ago show up inside another commit's diff;
`git status` flips between two unrelated change sets; commits describing a
different feature carry your hunks. A shared CSS or i18n file is the usual
victim.

**Cause.** Two agent sessions share one checkout. When either runs
`git add -A` / `git add .`, it sweeps in whatever the other session has in
flight — including unfinished edits and deletions.

**Fix.** In a shared worktree, stage explicit paths only (`git add <paths>`),
never `git add -A`; review `git diff --cached --name-only` against your own file
list before committing; commit small, verified slices early instead of leaving a
large dirty tree; for a long independent task, work in a separate worktree or
branch (`create_worktree`). Put what belongs to the change set in the commit
body, because the file list may later prove incomplete.

**Staging explicit paths is not enough.** `git commit` commits the whole
index, so a concurrent session's `git add -A` (or `git rm`) that lands between
your `git status` and your `git commit` rides along unseen — 2026-11-17 a commit
whose message described one doc change also deleted another session's six
`20261117-traffic-report/*` files, and the `--stat` output was the only tell.
Before committing in a shared tree, read `git diff --cached --name-status` and
compare it with your own list; if a foreign path is staged, leave it staged but
commit with `git commit -- <your paths>` (pathspec commit) or reset it out of
the index first. Verify after: `git show --name-status --format= HEAD` must list
exactly your files. To repair such a commit, `git reset --mixed HEAD~1` keeps
every worktree edit, so the other session's deletions stay deleted and only
need re-staging; do not `git checkout` their files back.

## 2026-11-18: staging synthetic content is twice as fragile

When the shared files already carry another session's WIP, the clean way to
commit only your own work is to stage a **synthetic blob** — `git show
HEAD:path` plus your edits — with `git update-index --cacheinfo`, leaving their
hunks in the worktree. A concurrent `git add` (theirs) replaces that index
entry with their worktree file wholesale: the commit keeps their WIP and drops
your staged content.

The `--cached --stat` immediately before the commit is not enough, because the
replacement can land in the gap. Check the **staged content** and do the commit
in the same shell command:

```sh
git show :path/to/file | grep -c 'renderTraffic'      # your marker > 0
git show :path/to/file | grep -c 'renderMappingAudit' # theirs == 0
git commit -F - <<'MSG'
...
MSG
```

Tell: the pre-commit stat said `252 insertions(+), 2 deletions(-)` but the
resulting commit reported `253 insertions(+), 42 deletions(-)`; afterwards
`git show HEAD:path | grep -c renderTraffic` was 0 while their marker was 95.
Verify `HEAD:path` after every shared-tree commit, not just the file list.

Repair without losing anyone's work: `git reset --mixed HEAD^` (index back to
the previous commit, worktree untouched), then restage the synthetic blobs and
commit again. The other session's changes return to unstaged and stay in the
worktree; never `git checkout` them away. The orphaned commit stays in reflog
only — do not push it.

## 2026-11-18: a path-filtered index check hides the foreign paths

Ran `git diff --cached --stat -- homepage`, saw only my three files, and then
`git commit -F -` **without a pathspec**. The commit carried 10 files: the three
mine plus another session's already-staged `castle/` work (`M `, `MM`, `A`).

The filter answers "are my files staged", not "what is staged". Before a
shared-tree commit, run `git diff --cached --name-status` with **no pathspec**
(or read `git status --porcelain` as a whole: a leading `M `/`A ` means staged).

Then commit by pathspec: `git commit -F - -- <your paths>` records only those
worktree files and leaves the rest of the index untouched — no unstage and
re-stage, so a foreign `MM` entry keeps its staged half exactly as it was.

Repair a commit that already swept foreign staged files without disturbing the
other session:

```sh
git reset --soft HEAD~1                    # HEAD back; index preserved as committed
git restore --staged <your paths>          # only if yours were staged
git commit -F - -- <your paths>            # pathspec commit
```

`git reset --mixed HEAD~1` also works but discards the whole index, so the other
session's `M ` / `A ` staged state is lost; prefer `--soft` here.

## 2026-11-18: replaying a cutover against a tree another session already changed

A rewrite script that asserts the pre-image (`assert s.count(old) == 1`) aborts
when someone already applied the same change. That abort is the guard working,
not a failure: before retrying, check whether the change is already in place —
`grep` the target line and `git log -<n> -- <path>` in the owning repo. If a
concurrent commit already carries the edit, report "already applied" and verify
the result; never force the write or reconstruct the old content to satisfy the
assert.

The same session may also add items/IDs to a shared list (a todo file, an index)
between your read and your write: a duplicate `H-010` appeared because the tail
was not re-read before appending. Re-read the file, insert against a unique
anchor, and grep the ID list (and the `_INDEX` count) afterwards.

If a doc cites a commit hash you did not make, check it before committing the
reference: `git cat-file -t <hash>` can find an object while
`git branch --contains <hash>` is empty — an amended/rebased duplicate. Fix the
reference to the commit that actually holds the work; a dangling hash in a work
record is not searchable later.

## `git commit --amend` targets whoever writes HEAD, not you

Same turn, second form: after committing my change, another session committed
twice to the same repo. My follow-up edit was staged and `git commit --amend
--no-edit` folded it into *their* latest commit, rewriting their message and
history. The tell is `git log -1` right after: the subject is not yours.

Recover: `git reflog -3` gives the pre-amend commit; `git reset --soft <that
sha>` restores their commit with your change still staged, then commit it on top
with your own message. Do not `--hard` (the other session's working tree may be
mid-edit).

Before any `--amend`, run `git log -1 --format='%h %an %s'` and confirm it is
your commit; if another session may be active in the repo, prefer a new commit
over `--amend` entirely.

## 2026-12-06: the second actor can be the human, and it looks exactly like a daemon

Committed `AGENTS.md` with a message explaining the change; seconds later a
commit `69178e2 "Update AGENTS.md"` appeared on the remote, the local branch was
fast-forwarded to it, and the `origin/master` tracking ref moved with it. It
read as an auto-commit daemon pushing with a generic message — I searched DSH
plugins, systemd timers, cron, hooks, `git config`, PATH wrappers and lost-found
objects for ~10 minutes. The owner had simply committed by hand and pushed.

**The misread.** "The message changed and it was pushed by something I did not
run" has two very different meanings, and only one is alarming:

- A daemon/plugin did it → a machine-local process has write-then-push access to
  a repo whose contents are instructions; that is a real incident worth fixing.
- The user did it → normal hand-off; the only loss is the message wording.

**Check before investigating.** The commit is the owner's work, so their own
channels answer faster than any process hunt:

    git log -1 --format='%h %an <%ae> %ad %s' --date=iso
    git reflog -3                     # commit, then "update by push"

Same author and email as your own commits prove nothing (one identity on one
machine). What actually distinguishes a human is a **short window and an
explainable message**: the owner pushed within seconds-to-minutes because they
were watching the file. If the timing fits an interactive user, ask them — one
question ("did you just commit and push this?") is cheaper than a filesystem and
process investigation. Only when nobody claims it, or it lands while the owner
is asleep, do the daemon hunt.

**Do not write a lesson for this case.** The process hunt for a human's manual
commit is wasted work, and the resulting "lesson" would teach the wrong thing
(that a pushed commit with someone else's message is suspicious). Record the
attribution in the work note instead — `commit <hash>, pushed by the owner by
hand` — so the next session does not repeat the investigation.

## 2026-12-10: `git commit --amend` targets HEAD, not "my commit"

Symptom: `git commit --amend --no-edit` was run seconds after my own commit, and
the resulting HEAD had **someone else's subject line** (`Record handing the
relay session to the panel`) with my file folded into it. In between, the other
session committed on top, so HEAD had moved and `--amend` rewrote *their* commit
— no error, exit 0.

Repair (keeps both sides):

```sh
git reflog -5                 # find the other session's pre-amend sha
git reset --soft <their-sha>  # HEAD back to their commit; index keeps my delta
git diff --cached --stat      # must list only my files
git commit -m "..."           # my change becomes its own commit
git show --stat <their-sha>   # confirm their commit still has its files
```

Rules for a shared tree: never `--amend` unless `git log -1 --format=%s` still
shows *your* subject; re-read `git log -1` before any history rewrite; prefer a
new commit over an amend; if you must amend, capture the sha first and compare
`git rev-parse HEAD` against it in the same command.

## 2026-12-16: commit from a private index, and swap the branch with a CAS

A parallel session running `git add --all` (its own commit flow, or a DSH-style
workspace snapshot) can rewrite the shared index at any moment, so every recipe
above still has a gap between "the index holds my content" and "the commit runs".
Taking the shared index out of the path closes it: build the commit from a
throwaway index and move the branch with a compare-and-swap.

```sh
export GIT_INDEX_FILE=/tmp/my-index     # git now ignores .git/index entirely
PARENT=$(git rev-parse HEAD)
git read-tree "$PARENT"
BLOB=$(git hash-object -w /tmp/my-version-of-file.vue)
git update-index --add --cacheinfo 100644,"$BLOB",path/in/file.vue
TREE=$(git write-tree)
COMMIT=$(git commit-tree "$TREE" -p "$PARENT" -m "...")
git update-ref refs/heads/master "$COMMIT" "$PARENT"   # non-zero if HEAD moved
git reset --mixed HEAD                  # mixed: worktree edits stay untouched
```

`git update-ref <ref> <new> <old>` is a compare-and-swap: if the other session
committed in between it fails and nothing moves — re-read HEAD and redo, never
force with `-f`. The worktree and the real index are not touched by the commit
itself; the trailing `git reset --mixed HEAD` is what stops the shared index
from showing your now-committed hunks as staged. Confirm the content of the
commit, not just its file list: `git show HEAD:path | grep -c <your marker>`.

When the shared file also carries their WIP, do not strip it in the worktree:
write your intended content to a temp file, `hash-object -w` that, and
`--cacheinfo` the blob, so their hunks stay in the worktree and out of your
commit.

Verified 2026-12-16 in `~/Projects/Mine/contact`: a parallel session's
`untagged` hunks sat in the same file while its `git add --all` was running;
the commit carried exactly the three intended paths, and their feature stayed
in the worktree.
