# The agent sandbox cannot reach the user systemd manager (and sudo)

Two distinct blockers show up in one shell; both are about reach, not about the
host being broken.

## Signal 1: `systemctl --user` cannot connect

```
$ systemctl --user status gitpim.service
Failed to connect to user scope bus via local transport: 没有可用的数据
```

while the same shell can reach the manager another way:

```
$ busctl --user list | head        # lists units -> manager is alive
$ python3 -c 'socket...connect("/run/user/1000/systemd/private")'   # ok
```

`systemctl` special-cases the private socket; forced through the session bus it
works:

```
SYSTEMCTL_FORCE_BUS=1 systemctl --user list-units --type=service
```

Check with `SYSTEMCTL_FORCE_BUS=1` before concluding the unit or the manager is
broken, and never "fix" it by touching `/run/user/<uid>/systemd/private`.

## Signal 2: `sudo` refuses to elevate

```
$ sudo -n true
sudo: The "no new privileges" flag is set, which prevents sudo from running as root.
```

That is the sandbox's `NoNewPrivileges`, not a sudoers problem: no `eqr-ops`
allowlist entry can help. Both signals clear when the operation runs with full
host access (in DSH, the `danger-full-access` file policy/approval path). Passing
`no_new_privs` is also why `pkexec` is useless here — see
`eqr-task project show E` (the `eqr-ops` broker; that lesson moved to the board).

Sequence that avoids wasted turns: run the read-only probe first
(`SYSTEMCTL_FORCE_BUS=1 systemctl --user is-active <unit>`, `sudo -n eqr-ops
status caddy`); if either fails with the messages above, switch the session's
sandbox instead of rewording the command.

Evidence (2026-12-06, GitPIM rollout): in the default sandbox `systemctl --user
is-active` failed with the message above and `sudo -n true` returned the
`no new privileges` error, although `/run/user/1000/bus` accepted a raw connect
and `dbus-send` saw `org.freedesktop.systemd1`. With full host access the same
commands returned `active` and `sudo -n eqr-ops status caddy` reported
`caddy.service` running.
