# PrivateTmp=true hides test state placed under /tmp

Trigger: a throwaway systemd unit (copy of a production unit) starts, prints the
state directory it was given, then behaves as if that directory were empty — in
this case it bound the *default* port 8080 instead of the configured 18895 and
failed with `bind: address already in use`, while the host copy of the file was
present and correct.

Cause: the unit carried `PrivateTmp=true` from the production template. Inside
the unit namespace `/tmp` is a fresh tmpfs, so `/tmp/<name>/config.yaml` written
on the host does not exist for the process. The app then did what it is designed
to do with a missing config: wrote its embedded default and continued. Nothing
in the journal says "config not found" beyond the resolved paths.

Check before starting a throwaway unit:

```sh
grep -n 'PrivateTmp' unit            # or: systemctl --user show <unit> -p PrivateTmp
```

- Keep test state under `$HOME` (for example `~/.local/share/<name>-test`), not
  `/tmp`, whenever the unit sets `PrivateTmp=true` (or `PrivateDevices=true`
  with device nodes).
- Read the **effective** values out of the app's own startup log — the listen
  address, the config path, the data root — and compare them with what you
  intended. "The path I passed" proves nothing; the process may have fallen back
  to a default.
- Assert the fallback smell explicitly: an app that writes its embedded default
  config on a missing file turns an invisible path into a silent default. Check
  `stat` of the file from *inside* the unit (`systemctl --user cat` plus a
  temporary `ExecStartPre=/bin/sh -c 'ls -l …'`) when in doubt, or simply place
  the state where the sandbox can see it.

Evidence (2026-12-06, GitPIM): a sandbox unit rendered from
`deploy/gitpim.user.service` with `SYSTEM_DIR=/tmp/gitpim-sandbox/state` logged
`config /home/catroll/.config/gitpim/config.yaml (embedded default)`, recreated
the config inside the private tmp and tried `listen tcp 127.0.0.1:8080: bind:
address already in use` (8080 belongs to wlb-homepage). Re-running with
state under `~/.local/share/gitpim-sandbox-test` bound 18895 and the same run
then proved the Git save path (`git -C …/data/tester log` showed
`gitpim: create event …`).
