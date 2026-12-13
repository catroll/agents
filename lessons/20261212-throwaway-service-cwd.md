# A test daemon started in the checkout writes its keys there

**Signal:** `git status` shows untracked `tinyauth_oidc_key` and
`tinyauth_oidc_key.pub` at the repo root after a throwaway service was started
for an integration check.

The service writes its signing key relative to the working directory, so
starting it with the checkout as `cwd` — even with an overridden database path
and port — drops private material into the tree. A key file that lands in a
repo is one `git add -A` away from being committed.

Check: after running any locally-built daemon, run `git status --short` and
look for new untracked key/db/log files; start such a daemon with `cd` into a
`mktemp -d` directory and remove the directory afterwards.

Verified 2026-12-12 on `eqr`: a test tinyauth on port 3999 left
`tinyauth_oidc_key` (0600) and `tinyauth_oidc_key.pub` in the `winnie` checkout;
removed before the next commit.
