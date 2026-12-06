# Rewriting a signed history with filter-repo rehashes everything; limit the range

Symptom: purging one recently-added file from a 15.7k-commit repository with
`git filter-repo --invert-paths --path <file>` changed **12,459 of 15,727 commit
hashes**, including 2022 commits that could not possibly contain the file. Every
tag moved, so a force push would have had to rewrite the whole public history.

Cause: the repository's history contains **GPG-signed commits** (here from Gitee:
`committer Gitee <noreply@gitee.com>` plus a `gpgsig` header). filter-repo cannot
carry a signature through a rewrite, so it strips `gpgsig`; the commit object
changes, its hash changes, and every descendant cascades. Compare raw objects to
confirm:

```bash
diff <(git cat-file commit <old>) <(git cat-file commit <new>)
# only the parent line differs -> the divergence is further down, not here
```

The rule: **rewrite only the range that can contain the problem.** If the file
was added at commit X, rewriting `X^..HEAD` is sufficient and leaves everything
older — signatures, tags, published hashes — untouched:

```bash
git filter-branch --force --index-filter \
  "git rm --cached --ignore-unmatch --quiet -- <paths>" \
  --prune-empty -- X^..master
```

Here that was 342 commits rehashed instead of 12,459, tags untouched, and the
Gitee signatures preserved. Cost: ~20 s. filter-branch is deprecated but it is
the tool that supports a **range**; filter-repo rewrites whole refs and has no
range option. Use filter-repo when the problem predates everything reachable
(fresh repo, leaked blob at the root); use filter-branch with an explicit range
when it was introduced recently.

Verify a rewrite in this order, not by trusting the tool's summary:

1. `git log master -- <paths>` → must be empty, on the **branch**, not `--all`
   (filter-branch leaves `refs/original/`, which keeps the old objects alive and
   makes `--all` look dirty).
2. `git cat-file -e <old-blob>` → must fail *after* deleting `refs/original` and
   `git gc --prune=now`.
3. `git rev-parse HEAD^{tree}` → must equal the pre-rewrite tree: a history
   rewrite should change history, never the current content.
4. Count changed commits (`comm -13`) — if it is most of the repo and the target
   was added recently, stop and limit the range.

Do the rewrite in a bare clone (`git clone --bare .`) and fetch the result back as
a temporary ref before `git update-ref`; that leaves a dirty working tree alone
and gives you a verification point before the branch moves. Take a
`git bundle create --all` backup first — it is the only way back once refs move.

See also: `work/2026/Q4/12/20261204-wlb-credentials-purge.md`.
