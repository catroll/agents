# Adding an entry to the personal homepage navigation

Trigger: a new local service should appear under
<https://eqr.hosts.d3v.cn/home>, or an existing link/status is wrong.

## Where the data lives

`tools/homepage/data/*.csv`; personal services are in
`tools/homepage/data/01-个人.csv`, header:

```csv
name,url,description,tags,service
```

One row per site, in the order it should appear in its tag column. `tags`
decides the column/group (项目, 服务, AI, 搜索, 工具, 财经, 影音, Woody, ...); a
new tag creates a group, so prefer an existing one. `description` is the
one-line subtitle, not a repeat of the name.

## Row shape and service status

```csv
家用账簿,https://money.eqr.hosts.d3v.cn/,个人记账 · 预算 · 月报,项目,systemd-user:money.service
```

- `service` is optional; leave it empty for external sites.
- Managers: `systemd-user:<unit>`, `systemd:<unit>`, `supervisor:<program>`.
  Separate multiple services in one cell with `|` or commas, and quote the
  whole cell if it contains a comma.
- The unit/program must actually exist, otherwise the page shows `unknown` or
  the toggle fails. A `systemd-user` unit also has to be `enabled` if it should
  survive logout; this machine's user units only run with a login session by
  policy.
- The admin UI writes these CSV files, so a later browser edit can reformat
  them. Keep the file valid CSV and avoid hand-written comments mid-table.

## Apply and verify

The homepage fingerprints CSV name/size/mtime, so no restart is needed:

```sh
curl -fsS http://127.0.0.1:8080/home/ | grep -F '家用账簿'
curl -fsS http://127.0.0.1:8080/home/api/services |
  python3 -c 'import json,sys; d=json.load(sys.stdin); print([s for s in d["services"] if "money" in s["ref"]])'
# [{'ref': 'systemd-user:money.service', 'state': 'running', ...}]
```

Check the rendered anchor too, not only the search index: the link must be the
public HTTPS host (`https://money.eqr.hosts.d3v.cn/`), never the loopback port.
If the page still shows the old rows, confirm the service runs with the expected
`-data` directory and that you edited the file it reads (`config.yaml`
`data_dir`), not merely a checkout copy.

A brand-new `service` ref only enters `/home/api/services` after the index page
has been rendered once: `handleIndex` is what calls `services.SetRefs()` on a
reloaded CSV. Query `/home/api/services` first and a freshly added row looks
like it has no service; `curl -fsS http://127.0.0.1:8080/home/` first, then
re-query (2026-12-06, adding `contact.service`).

## Caddy is a separate step

The homepage is public; the service link is not. A new host needs its own
`@service`/`handle` block in the Caddy template and the full config, plus the
tinyauth gate. Adding the CSV row alone produces a visible link to a 404/502.
See `20261130-tinyauth-service-onboarding.md`.

## Evidence from the ledger entry

- Row added above TOTP in `01-个人.csv`.
- `/home` rendered `<a href="https://money.eqr.hosts.d3v.cn/">` and
  `/home/api/services` reported `active (running)` for
  `systemd-user:money.service`.
- No `wlb-homepage` restart was necessary.
