# acme-webui (acme-webui) — TODO

> Project: `~/Projects/Mine/acme-webui` (web panel for the local acme.sh)
> Prefix: AW
> Next ID: AW-010
> Updated: 2026-12-06

## Theme: certificate operations

### Batch B20261205-launch — first release, installed on this host (done 2026-12-05)

Built, installed as `acme-webui.service`, exposed at
`https://acme.eqr.hosts.d3v.cn` behind tinyauth. Work note:
[20261205-acme-webui.md](../../Projects/Mine/WLB/work/2026/Q4/12/20261205-acme-webui.md).

- [x] **AW-001** [P1][B20261205-launch] Ship the panel: certificates, jobs,
  ntfy push, DNS API credentials, acme.sh log
  -> done 2026-12-05 (`make check` green; browser checks 10/10; skip renewal
  under the installed unit returned exit 2)

### Batch B-backlog — unplanned (open)

- [ ] **AW-002** [P1][B-backlog][user] Point push at a real ntfy topic and send a
  test message
  - Done when: Notifications page records a `sent` test and a rotation message
    arrives on the phone
  - Ev: `notify.ntfy.topic` set (or the form saved); history row `test / sent`

- [x] **AW-003** [P2][B-backlog] Decide whether a second operator needs
  authorization or a force-renew cooldown
  -> done 2026-12-05 (decision: one operator on a trusted host; proxy groups are
  not consulted and the force button stays; recorded in
  `docs/operations.md` section 7 "Residual risk")

- [x] **AW-004** [P3][B-backlog] Review job-history retention once it has grown
  -> done 2026-12-05 (accepted: ~500 B per job file plus a few KB of log, ~50 MB
  per year at 15 certs/day, no automatic pruning; the documented `find -mtime
  +365 -delete` prune command is in `docs/operations.md` section 7; current
  state is 20 KB for 1 job)

- [ ] **AW-005** [P2][B-backlog] Verify the root install on a host that runs acme.sh as root
  - Done when: `sudo ./scripts/install.sh` on such a host leaves the system unit active,
    `/etc/acme-webui/config.yaml` 0600, and a renewal records `skipped` or `success`
  - Ev: `systemctl status acme-webui`, one job under `/var/lib/acme-webui/jobs/`
  - Why open: this host has no root acme.sh, so root mode was only dry-run and
    `systemd-analyze verify` tested here

- [x] **AW-006** [P1][B-backlog] Move the certificates of the Cloudflare-hosted zones
  from `dns_ali` to `dns_cf`
  - Why: `d3v.cn`, `ectrump.com` and `saltadmin.com` now answer from
    `*.ns.cloudflare.com`, while all 15 certificate configs still record
    `Le_Webroot='dns_ali'`. The Aliyun key the panel holds is denied by policy
    (`InvalidAccessKeyId.AccessPolicyDenied` from `alidns.aliyuncs.com`, job 5/7
    on 2026-12-06), so those renewals — and `markjour.com`, still on hichina —
    fail today. Next renewal times start 2026-12-16 13:12 UTC.
  - `dns_cf` already works: the panel config and `account.conf`
    (`SAVED_CF_Token`, written 2026-12-06 03:22) hold the same token, it lists
    six zones (`catroll.com`, `d3v.cn`, `ectrump.com`, `kwicoo.com`,
    `saltadmin.com`, `sennyin.com`), DNS read works on all three cert zones, and
    dns-test job 8 added, resolved and removed a TXT record.
  - Blocker [user]: decide for `markjour.com`, which is not in that Cloudflare
    account — either a working Aliyun AccessKey with Alidns permission, or move
    the zone to Cloudflare. Everything else can proceed without new secrets.
  - Done when: every certificate in those zones records
    `Le_Webroot='dns_cf'`, a forced reissue succeeds, and the 21:10 cron
    renewal passes with only `account.conf` credentials (the cron run does not
    see the panel's environment).
  - Ev: `~/.acme.sh/<cert>/<cert>.conf` (`Le_Webroot`), a green DNS Test job,
    one successful reissue job, `SAVED_CF_Token` in `account.conf`
  - Cleanup: dns-test job 6 was killed before its remove step and left
    `acme-webui-bad6bcea.catroll.com` TXT in the `catroll.com` zone.
  -> done 2026-12-06 (14 certificates reissued with `--dns dns_cf --force`
  without `CF_*` in the environment, so `account.conf` supplied the token —
  the cron path; each 7-13 s, SANs unchanged, all `Le_Webroot='dns_cf'`, new
  expiry 2027-03-05, `acme.sh --cron` skips all 15 afterwards. Staging
  wildcard smoke test first. Evidence and per-certificate logs:
  `~/.cache/dns-migration/20261206-0328/`, work note
  `WLB/work/2026/Q4/12/20261206-dns-provider-migration.md`.)

- [ ] **AW-007** [P1][B-backlog][user] Resolve `markjour.com` before its 2026-12-16 renewal
  - Why: the zone is still on `dns9/dns10.hichina.com`, its Aliyun credential is
    denied by policy (`InvalidAccessKeyId.AccessPolicyDenied`), and it is the
    only certificate left on `dns_ali`. The renewal will fail.
  - Two ways out: a working Alidns AccessKey in the panel, or move the zone to
    Cloudflare and reissue with `dns_cf` like the other 14.
  - Done when: `markjour.com_ecc` renews (or records `dns_cf` and is reissued),
    and `acme.sh --cron` shows a next renewal past 2027 for it.

- [x] **AW-008** [P3][B-backlog] Delete the orphan test record
  `acme-webui-bad6bcea.catroll.com` (TXT) left in the `catroll.com` zone by a
  killed dns-test job
  - Why open: writing to a third-party DNS zone needs the owner's go-ahead
  - Ev: `GET /zones?name=catroll.com` TXT list no longer contains it
  -> done 2026-12-06 (owner approved; record id `9c45375fc518d9d0eb3acd71e97a7407`
  deleted through the Cloudflare API; the zone's TXT list now holds only its own
  `hello world` entry. The next dns-test writes under `_acme-challenge.`, so a
  killed job's leftover record is easier to spot.)

- [x] **AW-009** [P1][B-backlog] Let a certificate be moved to another DNS
  provider from the panel, and show which hook each certificate renews through
  - Why: after the migration the hook is per certificate and invisible in the
    UI, so a dead provider only surfaced at the renewal date
  - Done when: the certificate page changes the provider (forced reissue, same
    names/key/CA), and both the certificate list and the DNS API page show the
    hook and its credential state
  -> done 2026-12-06 (commit `2526dab`; `make check` green, 6 new tests; live
  panel at `https://acme.eqr.hosts.d3v.cn` shows dns_cf for 14 certificates and
  dns_ali for markjour; refusal paths verified live: unknown hook 303 without a
  job, `markjour.com` -> `dns_cf` refused because Cloudflare manages no zone for
  it. Installed with `scripts/install.sh --bin bin/acme-webui`, health ok.)
