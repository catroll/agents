# A hand-run retention script's window decays to "since the last run"

**Signal.** A table or directory that some script trims to N days still holds far
more than N days of data, and the host is drifting back to full. The cutoff is
computed *inside* the script at run time, so with nothing scheduling it, "keep 7
days" silently means "keep everything since the last manual invocation".

Seen three times on `sctest.hosts.d3v.cn` (`/opt/woodycoder`, 50G root), where the
cleanup is always started by hand at irregular intervals:

| Check date | `casdoor.record.MIN(created_time)` | intended | actual | root usage |
| --- | --- | --- | --- | --- |
| 2026-10-18 | `2026-09-19` | 7 days | 22 days | 91%, 4.9G free |
| 2026-11-11 | `2026-11-04` | 7 days | 7 days (ran that day) | 91%, 4.8G free |
| 2026-12-14 | `2026-11-04` | 7 days | **40 days** | 91%, 4.7G free |

The 12-14 row is the tell: `MIN(created_time)` was byte-identical to the 11-11
row, because no run had happened in between. The script worked every time it was
invoked; `crontab -l` held only unrelated entries and there was no systemd timer.

**The check, before trusting any retention claim** (one query, no logs needed):

```sh
docker exec -e MYSQL_PWD=... woody-mariadb mariadb ... -e \
  'SELECT MIN(created_time), COUNT(*) FROM casdoor.record'
```

Compare `MIN(created_time)` with `now() - N days`. A directory-mtime count such as
`find <dir> -maxdepth 1 -mtime +30 | wc -l` is **not** equivalent: pruning the
contents updates the directory mtime, so already-pruned runs look recent and drop
out of the count.

**Fix is a schedule, not a larger `--days`.** A bigger window buys time and makes
the next drift worse. What has to exist is a caller: a cron/timer entry (the
cleanup here is a push-over-SSH tool, so the workstation timer, not the target
host) or an alert at a use threshold that names the script to run. The runbook
should state the last-run date and the expected `MIN(created_time)` after each
run, so the drift is visible without a forensic query.

**Corollary for the runbook itself.** Any document that says "we keep N days"
should also say *what invokes the retention* and *how to verify it is running*.
Where those two are missing, assume the window is "since the last run" — the
number in the document describes the script's intent, not the host's state.

Project copy of this incident and its procedure:
`~/Projects/Mine/WLB/tools/woody/docs/coder/no-disk-space.md`.

**Establish "the last run" from the record, not from memory.** The 12-14 check
first treated 2026-10-18 as the previous run and wrote "57 days"; the runbook's
newest dated section showed a hand-run on **2026-11-11** that had set
`MIN(created_time)` to 11-04, i.e. 33 days. Read the newest section of the runbook
(or the cleanup log directory) before writing "the last run was …"; a session's
own memory is a timeline, not an inventory of what happened on the host.
