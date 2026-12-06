# eqr-ops caddy-config-put exits non-zero after a successful install

Trigger: piping a Caddyfile into `sudo -n eqr-ops caddy-config-put` prints

```
Valid configuration
eqr-ops: installed /etc/caddy/Caddyfile (backup: /etc/caddy/Caddyfile.bak.YYYYMMDDHHMMSS)
/usr/local/bin/eqr-ops: 行 1: tmp: 未绑定的变量
```

and exits non-zero, so a caller using `set -e` aborts before `caddy-reload` and
Caddy keeps serving the previous configuration (a route built that way returned
404 even though the file on disk was correct).

Cause: `cmd_caddy_config_put` installs a trap with single quotes,
`trap 'rm -f "$tmp"' EXIT`, over a `local tmp`. The trap runs after the function
returned, `tmp` is out of scope, `set -u` makes the expansion fail, and the trap
failure changes the exit status — after the file was already validated and
installed. It also skips the cleanup: every run leaves a root-owned
`/tmp/eqr-ops-caddyfile.XXXXXX` (13 had accumulated by 2026-12-06, mode 0600).
`/usr/local/bin/eqr-ops` is generated from
`~/Projects/Mine/WLB/eqr/host/agent/eqr-ops`.

**Fixed 2026-12-06** in the tracked copy: the trap is `trap 'rm -f "${tmp:-}"'
EXIT` and the candidate is removed explicitly after `install` so nothing is left
when the function returns. Regression test
`eqr/host/agent/tests/test-caddy-config-put.sh` (wired into
`bash eqr/host/agent/install.sh check`) runs the function with a stub `caddy`
and asserts exit 0, empty stderr, the file installed and no new
`/tmp/eqr-ops-caddyfile.*`; it fails on the old script with the exact
`行 1: tmp: 未绑定的变量` message. The fix is only live after the owner runs
`sudo bash eqr/host/agent/install.sh install` (root password) — until then
`install.sh check` reports binary drift and the workaround below still applies.
The old root-owned leftovers need `sudo rm -f /tmp/eqr-ops-caddyfile.*`.

Until that lands, callers must not trust the exit code alone:

```sh
compose >"$tmp"
if ! sudo -n eqr-ops caddy-config-put <"$tmp"; then
    live=$(sudo -n eqr-ops caddy-config-get 2>/dev/null || true)
    [ "$live" = "$(cat "$tmp")" ] || exit 1
fi
sudo -n eqr-ops caddy-reload
```

Comparing the live file to the intended one distinguishes the trap noise from a
real validation failure (`validation failed; /etc/caddy/Caddyfile was not
changed`). After any install, reload explicitly and verify with a request —
`curl --resolve <host>:443:127.0.0.1 https://<host>/` — not just by reading the
Caddyfile.

Evidence: acme-webui `scripts/install-caddy-snippet.sh` install run on
2026-12-05; first run left the new block on disk but not loaded (404 through
the proxy), the compare-and-reload path fixed it (302 to the tinyauth login).
