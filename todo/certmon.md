# certmon (certmon) — TODO

> Project: `~/Projects/Mine/certmon` (domain and TLS certificate expiry monitor)
> Prefix: CM
> Next ID: CM-007
> Updated: 2026-12-06

## Theme: expiry monitoring

### Batch B20261206-launch — first release, verified but not deployed (done 2026-12-06)

- [x] **CM-001** [P1][B20261206-launch] Build the panel: monitors, checks,
  ntfy push, schedule, settings; same stack as acme-webui
  -> done 2026-12-06 (`make check` green; live `-once` against 7 targets gave
  ok/expiring/expired/failed as expected; 34 browser checks over CDP passed;
  commits `4db2b43`, `a55c9c6`)

- [x] **CM-002** [P2][B20261206-launch] Watch `.cn` registrations, which have
  no RDAP service
  -> done 2026-12-06 (WHOIS fallback through the IANA referral; live
  `d3v.cn` reports `WHOIS: whois.cnnic.cn:43`; parser and integration tests in
  `internal/monitor/whois_test.go`)

- [x] **CM-006** [P1][B20261206-launch] Certificates over HTTPS/SMTPS plus SMTP
  StartTLS, and show certificate/registration details
  - Why: a submission port (587) could not be checked, and the panel kept only
    the expiry, not the issuer/subject/registrar/NS that explain a problem.
  - Done when: StartTLS targets work, results carry issuer/subject org and CN,
    issued date, registrar, registration date and nameservers, and every page
    plus the push shows them
  -> done 2026-12-06 (starttls: smtp with greeting/EHLO/STARTTLS checks; direct
  TLS covers HTTPS 443/SMTPS 465; RDAP registration+nameservers, WHOIS
  registrar/creation/NS; live smtp.qq.com:465/587, smtp.gmail.com:587, d3v.cn,
  catroll.com, markjour.com; 63 -> 73 tests, browser checks green; commit
  `a648627`, service reinstalled at that version)

### Batch B-backlog — unplanned (open)

- [x] **CM-003** [P2][B-backlog] Decide whether to deploy the panel
  behind tinyauth at `certmon.eqr.hosts.d3v.cn`
  - Why: the project is built and verified but nothing is installed on this
    host; `scripts/install.sh` (user mode) and
    `scripts/install-caddy-snippet.sh install` are ready, and the Caddy block
    already points at 127.0.0.1:8797
  - Done when: `systemctl --user status certmon` is active, the site redirects
    unauthenticated requests to the login page, and the homepage/WLB entry is
    added
  - Ev: unit status, `curl -I https://certmon.eqr.hosts.d3v.cn` -> 302
  -> done 2026-12-06 (installed as `certmon.service` (active), Caddy block live,
  unauthenticated request 302 to `auth.eqr.hosts.d3v.cn/login`, homepage row
  added and `/home/api/services` reports `running`; first live run 6/6 ok.
  Same-host Origin bug found during that run and fixed in commit `46e9622`.)

- [ ] **CM-004** [P2][B-backlog][user] Point the expiry push at a real ntfy
  topic and send a test message
  - Done when: Notifications page records `test / sent` and a check with a
    problem delivers a message to the phone
  - Ev: `notify.ntfy.topic` set; push history rows `sent`

- [ ] **CM-005** [P3][B-backlog] Learn whether other registries need a WHOIS
  parser tweak
  - Why: WHOIS labels vary; the parser accepts the documented common ones and
    fails loudly otherwise, but only `.cn`, `.com`, `.net` and the RDAP path
    have been exercised here
  - Done when: a check of every domain the owner holds returns a date, or a
    documented "no readable expiry line" is accepted for a registry that
    publishes none
  - Ev: `certmon -once` output per domain, with the source in the detail
