# Locate a service's config through its unit, not by scanning the filesystem

## Signal

`find / -name "winnie.yaml" -o -name "settings.yaml"` ran past the 60 s tool
timeout and was moved to a background job, which then had to be killed. The file
is not even named either of those names — it is `apps/api/config.yaml`, and the
loader's default lives in Python (`_API_ROOT / "config.yaml"`), not on disk with
a guessable name.

## Why the scan cannot succeed

- A whole-filesystem `find` on this machine walks every git object, every
  `node_modules`, every model cache and every `.venv`. It is minutes of I/O for
  a file whose location is already recorded.
- The guessable-name approach assumes the name. The actual name is decided by
  code (`WINNIE_CONFIG`, else a computed root), so the search has no target it
  can confirm.

## The check that works

Read the unit first; it names the working directory and every environment file:

```bash
systemctl --user cat winnie-api.service | grep -E "WorkingDirectory|EnvironmentFile|Environment=|ExecStart"
```

That gave `WorkingDirectory=/home/catroll/Projects/Mine/winnie/apps/api` and
`EnvironmentFile=…/apps/api/.env` immediately. Then confirm the loader's default
in source rather than assuming a filename:

```bash
grep -n "WINNIE_CONFIG\|_API_ROOT" apps/api/src/winnie_api/settings.py
```

## Rule

When a value lives in a file whose path you do not know, resolve the path from
the thing that starts the process — the systemd unit, the Makefile target, the
container spec — or from the code that loads it. Never search `/` for it.

If a scan really is the only option, bound it: one project root, `-maxdepth`,
and an explicit timeout, so a wrong guess costs seconds instead of a killed job.
