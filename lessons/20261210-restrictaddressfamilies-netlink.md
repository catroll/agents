# `RestrictAddressFamilies` without AF_NETLINK makes `ip` fail with a netlink error

Trigger: inside a hardened systemd unit, a program that shells out to `ip`
(or does its own route/interface lookup) reports
`Cannot open netlink socket: Address family not supported by protocol`, or
silently concludes "no default route / unknown subnet" while the same command
works from the shell.

`ip` talks to the kernel over an `AF_NETLINK` socket. A unit that lists
`RestrictAddressFamilies=AF_INET AF_INET6 AF_UNIX` (a common "no raw sockets"
hardening line) removes it, so the command exits 1 and any caller that treats
empty output as "not found" moves on with wrong data.

Fix: add `AF_NETLINK` to the list when the service runs `ip`, `ss`, `ip neigh`
or any netlink client:

```ini
RestrictAddressFamilies=AF_INET AF_INET6 AF_UNIX AF_NETLINK
```

Reproduce without touching the real unit:

```sh
systemd-run --user --collect --wait \
  --property=ProtectSystem=strict \
  --property=RestrictAddressFamilies="AF_INET AF_INET6 AF_UNIX" \
  /usr/sbin/ip route show default
# -> Cannot open netlink socket: Address family not supported by protocol
```

with `AF_NETLINK` appended the same command prints `default via …`.

Evidence (2026-12-10, tools/netscan): the scanner's `detect_network()` returns
nothing under the unit and the page reports "无法自动识别网段", while the CLI
works; the both-changed-at-once caveat matters — the reinstall also needed a
`systemctl --user restart` (see
`eqr-task project show AW` for `StateDirectory=`; that lesson is on the board), so the transient-unit probe
above is what actually pinned the netlink line.
