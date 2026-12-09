# A forwarding unit reports `active` while the far end is unreachable

Observed 2026-12-08 on `eqr`, checking the CalDAV relay before adding a health
check.

## Signal

- `systemctl --user is-active winnie-cal-tunnel.service` → `active`.
- `systemctl --user show ... -p NRestarts` → **619**.
- `journalctl --user -u winnie-cal-tunnel.service --since -2h` → *no entries*,
  because the tunnel had since recovered. The outage left no trace in a recent
  window.
- The window that did show it, `--since -7 days`, was a wall of:
  `ssh: Could not resolve hostname woodyhosted01.hosts.d3v.cn: Temporary
  failure in name resolution` followed by `Scheduled restart job`.

`is-active` means "the unit's main process is (re)running". For `Restart=always`
that is true one second after every failed start, so a forwarding unit whose
destination is down is reported exactly like a healthy one. `NRestarts` is the
only local hint, and it resets when the operator restarts the unit by hand.

## Cause

The unit forwards to a remote listener (`ssh -R`). Its own process can run while
the remote side — DNS, the remote sshd, nginx, the remote account's key — is
broken. Nothing local knows the difference, so no local status can either.

## Check

Probe the same path the clients use, not the unit state:

```sh
printf 'user = "user:pass"\n' | curl -sS --config - -o /dev/null -m 8 \
  -w '%{http_code}\n' -X PROPFIND -H 'Depth: 0' https://public.example/dav/
```

`207` means the whole chain answers; a transport error or a `502` means it does
not, and the two are distinguishable only because curl fails *before* an HTTP
status exists (`curl exit 7` vs `HTTP 502`).

## Do

1. Put the end-to-end probe in the service's own status command, next to the
   loopback check, so "active" is never the whole answer.
2. Alert on a **transition with a threshold**, never per probe: three
   consecutive failures before one notification, one notification on recovery,
   and keep the "alert sent" flag on disk so a flapping link cannot spam the
   owner and a failed send is retried.
3. Keep the restart counter out of the alert message. `NRestarts=619` says the
   process kept starting; it does not say what broke, and the probe's failure
   text does.

## Negative results

- `RestartSec=5` + `Restart=always` did **not** eventually give up or go
  `failed`, so `systemctl --failed` was empty throughout the outage.
- The local Radicale answered `207` the whole time; the loopback probe could
  never have caught this.
- `journalctl` over a short window showed nothing after recovery, so the
  incident is only findable by `NRestarts` or by a wide `--since`.
