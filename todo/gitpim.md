# GitPIM (gitpim) — TODO

> Project: `~/Projects/Mine/GitPIM` (Git-backed calendar, todos and journals; Go + Vue)
> Prefix: GP
> Next ID: GP-007
> Updated: 2026-12-06

## Theme: first deployment

### Batch B20261206-holidays — rule-based holiday config (done 2026-12-06)

- [x] **GP-005** [P2][B20261206-holidays] Replace the built-in 2026 holiday
  table with an editable `holidays.yaml` in the Data Repo (rules, day-off
  flags, official spans, makeup workdays; CN + international festivals)
  - Done when: 2027 shows holidays from rules, festivals such as Christmas and
    Halloween render without changing the workday classification, and a broken
    file is rejected instead of silently dropping days
  - Ev: `make test` / `pnpm test` green; temp System Dir end-to-end run
    (statutory/makeup/festival kinds, 2027 fallback, external edit hot-reload,
    invalid YAML rejected with 400); live service returns 56 rows for 2026
  -> done 2026-12-06 (commit `15cfeef`; live Data Repo `a3bc92d`; ADR-0016
  amends ADR-0007; docs/impl/holidays.md)
  - follow-up same day: calendar cells list each festival on its own line,
    reserve two lines, "…" on overflow and a hover detail card (commit
    `a4f189f`)

- [ ] **GP-006** [P3][B-backlog] Edit `holidays.yaml` from the web settings page
  - Why: the config is file-first today; browser-only users can only read the
    settings note and must fall back to the CLI or the file API
  - Done when: the settings page can load, validate and save the holiday config
    without losing its comments
  - Ev: browser round-trip (add a festival, save, calendar refresh) and a
    rejected invalid rule rendered inline

### Batch B20261206-deploy — run it as a service and publish it (done 2026-12-06)

- [x] **GP-001** [P1][B20261206-deploy] Run GitPIM as a systemd `--user`
  service, put it behind the host Caddy and add it to the WLB homepage
  - Done when: the unit is enabled and active on `127.0.0.1:8795`,
    `https://gitpim.eqr.hosts.d3v.cn/` redirects unauthenticated browsers to
    tinyauth while bearer clients reach the API, and the homepage row reports
    the service state
  - Ev: `systemctl --user status gitpim.service` active; browser GET `/` -> 302
    to `auth.eqr.hosts.d3v.cn/login`; `GET /api/v1/me` with `Authorization`
    -> 401 JSON from the app, without -> 302; `/home/api/services` reports
    `systemd-user:gitpim.service running`
  -> done 2026-12-06 (unit rendered from `deploy/gitpim.user.service` by
  `scripts/install-service.sh`, Caddy block installed through eqr-ops and left
  matching (`make service-diff` / `make caddy-diff` clean), homepage row added
  and `make validate` reports 100 sites; `make test` green; commit `d37309c`)

### Batch B-backlog — unplanned (open)

- [x] **GP-002** [P2][B20261206-deploy] Create the first account and sign in
  through the shared tinyauth identity
  - Done when: an account exists in `~/.local/share/gitpim/users.csv`, the
    browser is recognised from the edge identity (no second login), and a write
    lands in the account's Data Repo
  - Ev: `user add catroll --remote-user catroll --name Woody`; loopback
    `GET /api/v1/me` with `Remote-User: catroll` -> `{"username":"catroll",
    "auth":"proxy","logout_url":...}`; a same-origin POST created a todo and
    `git log` showed `gitpim: create todo …`
  -> done 2026-12-06 (account linked to the tinyauth `catroll` identity;
  `trust_proxy_identity` on with loopback-only trusted_proxies; the test todo
  and its Data Repo were removed afterwards so the account starts clean;
  commit `60baf93`)

- [ ] **GP-003** [P3][B-backlog][user] Sign in once in a browser and confirm the
  SSO hop
  - Why: every layer below the portal was verified with curl, but only a real
    tinyauth login proves Caddy injects `Remote-User` for this site
  - Done when: opening `https://gitpim.eqr.hosts.d3v.cn/` after the portal login
    lands on the calendar without a GitPIM login form, and the user menu shows
    `catroll / Woody`
  - Ev: browser screenshot or `journalctl --user -u gitpim.service` audit line
    with `user=catroll`

- [ ] **GP-004** [P3][B-backlog] Back up the System Dir off this host
  - Why: `~/.local/share/gitpim` holds accounts, API keys and every Data Repo;
    there is no backup, and the Data Repos only push when a remote is set
  - Done when: a copy of the System Dir (or of each `data/{user}` repo) leaves
    the host on a schedule
  - Ev: restore one Data Repo elsewhere and `git log` shows its history
