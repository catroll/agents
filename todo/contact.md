# Contact (contact) — TODO

> Project: `~/Projects/Mine/contact` (self-hosted contact manager, Go + Vue)
> Prefix: CT
> Next ID: CT-008
> Updated: 2026-12-06

## Theme: first deployment

### Batch B20261206-deploy — run it as a service and publish it (done 2026-12-06)

- [x] **CT-001** [P1][B20261206-deploy] Run Contact as a systemd `--user`
  service, put it behind the host Caddy and add it to the WLB homepage
  - Done when: the unit is enabled and active on `127.0.0.1:8792`,
    `https://contact.eqr.hosts.d3v.cn/` redirects unauthenticated requests to
    tinyauth, and the homepage row reports the service state
  - Ev: `systemctl --user status contact.service` active; `GET /` -> 302 to
    `auth.eqr.hosts.d3v.cn/login`; `GET http://127.0.0.1:8792/` -> 200;
    `/home/api/services` reports `systemd-user:contact.service running`
  -> done 2026-12-06 (unit rendered from `deploy/contact.user.service` by
  `scripts/install-service.sh`, Caddy block installed through eqr-ops and left
  matching (`make service-diff` / `make caddy-diff` clean), homepage row added
  and `make validate` reports 99 sites; `make test` green, `make smoke` 81/81;
  commit `1f259ec`)

### Batch B20261206-sso — unified login through tinyauth (done 2026-12-06)

- [x] **CT-006** [P1][B20261206-sso] Take identity from the tinyauth gateway and
  link the existing account to the gateway user `catroll`
  - Done when: the app accepts only the gateway identity, maps `catroll` to the
    existing local account, the login/registration endpoints are closed, and
    the browser shows the original contacts without a second password
  - Ev: `GET /auth/me` with `Remote-User: catroll` returns `bob` /
    `KUVBEY88`; no header -> 401; unmapped user -> 403; `/auth/login` -> 403;
    `/auth/config` reports `trustProxy=true, localLogin=false`
  -> done 2026-12-06 (unit carries `CONTACT_TRUST_PROXY=1`,
  `CONTACT_LOCAL_LOGIN=0`, `CONTACT_PROXY_USER_MAP=catroll=bob`,
  `CONTACT_LOGOUT_URL`; the SPA bootstraps the session without a token and
  "log out" ends the tinyauth session; Caddy answers 401 for `/api/*` on an
  expired session. `make test` green (19 frontend tests incl. 6 store tests),
  `make smoke` 81/81; commit `fdd02ce`)

- [x] **CT-007** [P2][B20261206-sso] Rename the local account `bob` to the
  gateway name `catroll` and take the displayed name/email from tinyauth
  - Why: the account is only a data-directory owner now; the identity source is
    tinyauth, so the local name should match it and the profile fields should
    not be maintained twice
  - Done when: `users.json` holds `catroll` with the same ID/UID/data, the unit
    maps `catroll=catroll`, `/auth/me` returns `name`/`email` from
    `Remote-Name`/`Remote-Email`, and the UI shows the display name
  - Ev: curl outputs listed in `docs/operations.md#验证记录`; `make test`,
    `make smoke`, `make service-diff`, `make caddy-diff` green
  -> done 2026-12-06 (`data/users.json` renamed after a timestamped backup, ID
  `ed9e50da…`/UID `KUVBEY88`/bcrypt hash unchanged; `CONTACT_PROXY_USER_MAP`
  now `catroll=catroll`; `AuthUser`/`meResponse` carry `name`/`email`, sidebar
  renders `Woody Hu` and falls back to the username when the gateway sends no
  profile; avatar stays the initial because tinyauth v5.2.0's forward_auth does
  not forward `picture` (only OIDC userinfo has it). Live checks: profile
  headers -> `catroll`/`Woody Hu`/`ninedoors@126.com` with no password field,
  empty profile -> empty strings, unmapped `admin` -> 403, 6 contacts intact,
  forged headers at the edge -> 401.)

### Batch B-backlog — unplanned (open)

- [x] **CT-002** [P3][B-backlog] Replace the default `jwt.secret` in
  `data/config.yaml` with a random value
  - Why: after CT-006 the gateway mode never issues or accepts a JWT, so the
    default key is no longer an authentication bypass -- this is hygiene for the
    local fallback mode, which still reads it
  - Done when: the key is a fresh random string and `make service-restart`
    succeeds
  - Ev: `grep -A2 '^jwt:' data/config.yaml` (value not the default)
  -> done 2026-12-06 (64-char random secret written to `data/config.yaml`
  after taking a timestamped `.bak`; `make service-restart` healthy;
  `Remote-User: catroll` -> `/auth/me` 200, so the gateway path is unaffected.
  The old value was the public default, so nothing was lost by rotating.)

- [x] **CT-003** [P3][B-backlog] Back up `data/` (including `.keyfile`) off this
  host
  - Why: losing the key file makes every encrypted vCard, note and photo
    unreadable; there is no separate backup job for this repo yet
  - Done when: an encrypted copy exists outside the machine and a restore into
    a scratch directory decrypts a sample contact
  - Ev: restore log naming the backup and the decrypted sample
  -> done 2026-12-06 (`scripts/backup-data.sh` + `make backup`; snapshot
  `~/Documents/Mine/Sync/gitpim/contact/20261206T211714` = 22 files, 3.0M,
  `sha256sum -c` all OK, `diff -r` against live data shows no difference;
  restore drill on port 18792 returned bob/KUVBEY88 with 6/6 contacts and the
  sample "Alice Smith" decrypted. Recovery steps and the key-exposure warning
  are in `docs/operations.md#备份与恢复`.)

- [x] **CT-004** [P3][B-backlog][dep CT-006] Confirm nothing still needs the
  local login rate limiter
  - Why: CT-006 closed `POST /auth/login` and `/auth/register` in gateway mode,
    so the brute-force surface is gone; the limiter only matters if the app is
    ever run in local mode again
  - Done when: either a counter/cooldown exists with tests, or the decision is
    recorded in `docs/operations.md`
  - Ev: test output or the documented decision
  -> done 2026-12-06 (decision recorded in `docs/operations.md`
  "登录限流：不实现": the gateway closes both password endpoints and tinyauth
  enforces `AUTH_LOGINMAXRETRIES=3`; the note also states that switching back
  to `CONTACT_LOCAL_LOGIN=1` on a reachable port requires adding the throttle
  in the same change.)

- [ ] **CT-005** [P3][B-backlog] Verify the full SSO path in a real browser
  - Why: the gateway identity was proven over loopback and the edge gate with
    curl, but not a session travelling through Caddy -> app -> SPA
  - Done when: after signing in at tinyauth the UI opens as `catroll` with the
    original contacts and the sidebar shows the gateway display name, one CRUD
    round trip works, there is no second password prompt, and "log out" ends the
    tinyauth session
  - Ev: browser check notes (page loads, CRUD, logout redirect, no console
    errors)
