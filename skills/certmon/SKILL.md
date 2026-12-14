---
name: certmon
description: Add, remove or check domain and certificate expiry monitoring in the local certmon panel - edit the single YAML config, validate it, restart the unit, and read the first run. Use when asked to monitor a new domain's registration or a host's TLS certificate, when a domain or certificate is expiring, when the certmon panel shows stale or missing targets, or when someone says "add these domains to the monitor".
whenToUse: Adding or removing monitored domains / certificates, checking which
  names are already covered, reading days-left for a domain, or investigating
  why the panel does not show a target.
---

# certmon: add or remove a monitored name

`~/Projects/Mine/certmon` watches domain registrations and TLS certificates.
There is **no database**: one YAML file is the whole configuration, so every
change is a text edit plus a restart - four commands, not a source-reading
exercise.

| | Path |
| --- | --- |
| Config (0600, the only file you edit) | `~/.config/certmon/config.yaml` |
| Binary | `~/.local/bin/certmon` (repo build: `bin/certmon`) |
| Unit | `~/.config/systemd/user/certmon.service` |
| Panel | `http://127.0.0.1:8797`, public behind tinyauth at `https://certmon.eqr.hosts.d3v.cn` |
| Every config key, documented | `certmon.example.yaml` in the repo |

The state directory (`~/.local/state/certmon/`) holds past runs; never edit it.

## 1. Decide the target type

One call covers every name in the request:

```sh
~/.agents/skills/certmon/scripts/precheck.sh new1.com new2.org d3v.cn
```

Per name it prints whether **443 answers** and the **registration expiry with
days left** (RDAP, or the `.cn` registry WHOIS). Then:

- `443=yes` -> add a `tls` target **and** a `domain` target.
- `443=no` -> add **only** a `domain` target. A `tls` target there can only
  report `error`, which is noise in the daily push.
- `days` <= 90 -> already inside the house expectation; it shows as `expiring`
  on the first run. Report it; renewal is the owner's call, not this task.

A parked name whose A record points at `overdue.aliyun.com` is a stale hosting
resource, not an expired domain - RDAP still says `active`. Report both facts.

## 2. Check what exists, back up, edit

```sh
grep -n 'name:' ~/.config/certmon/config.yaml
cp -p ~/.config/certmon/config.yaml ~/.cache/certmon/config-$(date +%Y%m%d-%H%M)-before.yaml
```

Append inside `targets:` - `domain` targets take no port:

```yaml
  - type: domain
    name: example.com
    expect_days: 90          # what every owned domain carries
    note: what it is for
```

`expect_days: 90` makes a registration shorter than 90 days report `expiring`
before the global `warn_days: 21`. Do not add it to `tls` targets. The UI
(`/monitors`) edits one target at a time and applies immediately; the YAML is
faster and diffable for a list of names.

## 3. Validate, restart, run once

```sh
cd ~/Projects/Mine/certmon && ./bin/certmon -check -config ~/.config/certmon/config.yaml
systemctl --user restart certmon.service
curl -s -H 'Remote-User: catroll' http://127.0.0.1:8797/healthz; echo
./bin/certmon -once -config ~/.config/certmon/config.yaml
```

Expect `configuration is valid` with the new count, `"status":"ok"`, then one
line per target. Anything `error` means the name or the type is wrong - fix it
before reporting done. Locally the panel needs the identity header on every
`curl`, or it answers 403 by design.

## 4. The gotchas that cost the most time

- **A hand edit needs the restart.** No file watcher, no SIGHUP:
  `Manager.Reload()` exists but nothing calls it. A "target missing" report is
  almost always an edit that was never followed by a restart.
- **A `-once` run shows up on the panel's next page load.** The service re-reads
  the state directory on every request, and a run lock there keeps one check at
  a time: an overlapping `-once` prints `a check is already running; skipped`
  and exits 0. No restart is needed before quoting a run id.
- **The host crontab is the schedule owner when the panel may be logged out.**
  The user unit stops with the session; `scripts/install-cron.sh` installs one
  marked block (`--dry-run`, `--uninstall`) and `schedule.enabled: false` stops
  the panel from scheduling too. The panel cannot read the crontab under its
  sandbox, so the script and every `-once` record the entries in `meta.json`
  and the Overview shows that snapshot.
- **`.cn` has no RDAP** - those targets read `whois.cnnic.cn` and `detail` says
  `WHOIS: ...`. That is the designed path (CM-002), not a defect.
- Renaming a target or changing its port creates a new identity and splits the
  history; the UI's Edit keeps it. The limit is 500 targets.

## 5. Record it, then stop

Same turn: one `[certmon]` line in the day's WLB weekly file naming anything
already expiring, and a board task only when follow-up work exists (a name in
the warning window, a broken zone). The config file is not in git - the repo
commit is for code changes only.
