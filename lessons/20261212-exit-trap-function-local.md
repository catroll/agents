# EXIT trap on a function-local makes a successful command exit 1

**Signal:** `sudo -n eqr-ops caddy-config-put < new` prints `installed ...` and
then `/usr/local/bin/eqr-ops: 行 1: tmp: 未绑定的变量`, exit code 1; a chained
`&& sudo -n eqr-ops caddy-reload` therefore never runs, and the live config
keeps the old behaviour although the file on disk was replaced.

Cause: the function sets `trap 'rm -f "$tmp"' EXIT` where `tmp` is declared
`local`. The trap is process-wide and runs after the function has returned, so
`$tmp` is gone; under `set -u` the expansion aborts the script with status 1
after the work already succeeded.

Check: a privileged helper that reports success yet exits non-zero — read `$?`
before chaining, and verify the artifact (here: `grep` the new line in the
installed file) instead of trusting the exit code. Run the follow-up command
on its own line, not behind `&&`.

Fix at the source: trap a global variable, set the trap in `main`, or run the
cleanup in a subshell (`tmp=$(mktemp); ( ... ); rm -f "$tmp"`), so the name is
still in scope when the trap fires.

Verified 2026-12-12 on `eqr`: `eqr-ops caddy-config-put` installed the Caddyfile
(backup taken, `make web-service-check` in sync) but exited 1; a separate
`eqr-ops caddy-reload` then applied it. Source lives in
`~/Projects/Mine/WLB/eqr/host/agent/eqr-ops`.
