# Onboarding a loopback app to tinyauth at `*.eqr.hosts.d3v.cn`

Trigger: add a local web app to the existing tinyauth SSO, or debug a new
`<name>.eqr.hosts.d3v.cn` host that answers 404/502 or shows the wrong app.

## Checklist that avoids the usual traps

1. **Pick a port nobody owns — including Caddy routes.** `ss -tlnp` only shows
   live listeners; a port can be free because its service is down while a Caddy
   `reverse_proxy` still reserves it. Grep every block first:
   ```sh
   ss -tlnp | grep -E '127\.0\.0\.1:(3000|80|443|8[0-9]{3}|[0-9]{4})\b'
   grep -n 'reverse_proxy 127\.0\.0\.1:' /path/to/Caddyfile
   ```
   In the 2026-11-30 ledger onboarding, 8788 was free but is TOTP's documented
   port (`tools/totp/main.go` `defaultListen`), and the ledger had silently
   taken it over: `otp.eqr.hosts.d3v.cn` served the ledger. Move the new app,
   never the reserved one; the ledger moved to 8791.

2. **Run the app on loopback only**, in a persistent `systemd --user` unit with
   `WantedBy=default.target`, a stable Node/binary path, and an
   `EnvironmentFile=-%h/.config/<app>/<app>.env` for local overrides. Keep the
   unit in the project (`deploy/*.service.in` + `scripts/install-service.sh`)
   and install with `make service-install`; write the outside copy only through
   that script. `ProtectHome=read-only` plus `ReadWritePaths=<data dir>` is
   enough for a SQLite app.

3. **Add the host to Caddy in both places.** The full config is
   `eqr/host/caddy/Caddyfile`; the `*.eqr.hosts.d3v.cn` snippet is rendered from
   `tools/homepage/deploy/caddy/hosts.caddy.in`. The homepage installer strips
   everything between `# >>> wlb-homepage` and `# <<< wlb-homepage` and
   re-appends the template, so editing only `/etc/caddy/Caddyfile` or only
   `eqr/host/caddy/Caddyfile` loses the route on the next install. Update the
   template and both copies, then install:
   ```sh
   sudo -n eqr-ops caddy-config-put < eqr/host/caddy/Caddyfile
   sudo -n eqr-ops caddy-reload
   ```
   `caddy-config-put` prints `Valid configuration` and makes a timestamped
   backup. Do not use `pkexec`; do not hand-edit `/etc/caddy/Caddyfile`.

4. **Use the route wrapper and strip client identity before the gate.**
   `forward_auth`'s `copy_headers` is the only trusted source of
   `Remote-*`; without `route`, Caddy can sort the strip after `forward_auth`
   and delete the identity it just set:
   ```caddyfile
   @money host money.eqr.hosts.d3v.cn

   handle @money {
       route {
           request_header -Remote-User
           request_header -Remote-Name
           request_header -Remote-Email
           request_header -Remote-Groups
           forward_auth 127.0.0.1:3000 {
               uri /api/auth/caddy
               copy_headers Remote-User Remote-Name Remote-Email Remote-Groups
               @unauthenticated status 401
               handle_response @unauthenticated {
                   redir * {http.reverse_proxy.header.X-Tinyauth-Location} 302
               }
           }
           reverse_proxy 127.0.0.1:8791
       }
   }
   ```

5. **Do not stack the app's own auth on top.** tinyauth identifies the browser
   at the edge; the app stays loopback-only and does not need Basic auth. Two
   prompts (`MONEY_AUTH` plus tinyauth) look like a broken login. Conversely,
   an app that reads `Remote-User` must reject the Caddy placeholder
   `{http.reverse_proxy.header.Remote-User}` — see
   `20261119-caddy-copy-headers-placeholder.md`.

6. **Verify the gate, not just the page load.** From the host, resolving the
   wildcard to loopback:
   ```sh
   curl -sS -o /dev/null -w 'direct: %{http_code}\n' http://127.0.0.1:8791/
   curl -sS --resolve money.eqr.hosts.d3v.cn:443:127.0.0.1 \
     -o /dev/null -w '%{http_code} %{redirect_url}\n' \
     https://money.eqr.hosts.d3v.cn/
   # 302 https://auth.eqr.hosts.d3v.cn/login?login_for=app&redirect_uri=...
   curl -sS --resolve auth.eqr.hosts.d3v.cn:443:127.0.0.1 \
     -o /dev/null -w 'login: %{http_code}\n' \
     'https://auth.eqr.hosts.d3v.cn/login?login_for=app&redirect_uri=https%3A%2F%2Fmoney.eqr.hosts.d3v.cn%2F'
   ```
   The login page must be 200 and the redirect must carry the original URL. A
   browser sign-in is the only part a cookie-less curl cannot prove; check it
   once manually after a credentials change.

7. **Check the dependency before reloading.** `tinyauth.service` is a
   system-level unit at `/opt/tinyauth/tinyauth`; `curl
   http://127.0.0.1:3000/api/healthz` must be 200 before `caddy-reload`, or
   every gated host returns 502. See
   `20261118-forward-auth-gate-before-backend.md`.

> **Update 2026-12-06 — two Caddy shapes are acceptable.** Step 3 describes the
> `@money`-style route inside the wildcard block, which must be mirrored in
> `tools/homepage/deploy/caddy/hosts.caddy.in` because the homepage installer
> re-renders that block. Since acme-webui, info-panel, certmon and contact use
> a *separate exact-host site block* with its own `# >>> <app>` markers and a
> project installer (`scripts/install-caddy-snippet.sh install`, writing through
> `eqr-ops caddy-config-put`), the homepage template does not need touching —
> the exact host shadows the wildcard block and the homepage install only
> replaces its own markers. `eqr/host/caddy/Caddyfile` is a `collect.sh`
> snapshot regenerated from the host, not a hand-edit target; leave it to the
> collector and keep the block's source in the app repo's `deploy/caddy/`.

## Evidence from the ledger onboarding

- `money` moved from 8788 to 8791; `money.service` active; direct `200`, gated
  `302 /login?login_for=app&redirect_uri=...`, login page `200`.
- Caddy installed via `eqr-ops` with backup
  `/etc/caddy/Caddyfile.bak.20261130120254`; `caddy validate` passed.
- Homepage showed the row immediately because its CSV loader fingerprints file
  mtime; service state `running` came from `systemd-user:money.service`.

## Related

- `20261119-gate-page-not-api.md` — gate the API the SPA calls, not only the
  document.
- `20261119-forward-auth-connection-error-skips-handle-response.md` — auth
  outage yields 502, `handle_response` does not run.
- `20261118-forward-auth-gate-before-backend.md` — health-check the gate before
  installing.
- `20261130-homepage-csv-navigation.md` — the nav side of the same task.
