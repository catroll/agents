# Restarting a shared checkout's service publishes every session's uncommitted code

## Signal

`systemctl --user restart winnie-api.service` then, seconds later:

```
File "/home/catroll/Projects/Mine/winnie/apps/api/src/winnie_api/main.py", line 59, in <module>
    from winnie_api.phone_calendar import router as phone_sync_router
File ".../winnie_api/phone_calendar.py", line 32, in <module>
    from winnie_contacts import ContactServiceError
ModuleNotFoundError: No module named 'winnie_contacts'
systemd: winnie-api.service: Main process exited, code=exited, status=1/FAILURE
```

`systemctl is-active` reports `activating` (the unit is crash-looping), and the
service is down.

## Cause

The checkout is shared: several agent sessions edit it at once, and the venv
installs every package as **editable**, so the unit runs the working tree, not
`HEAD`. On 2026-12-15 another session was mid-way through adding a new package
(`packages/winnie-contacts/`, untracked) and had already added its import and
its `pyproject.toml` path dependency, but had not installed it into the API
venv. Restarting to apply an unrelated config change therefore loaded *their*
half-finished change first, and the process died on import.

`git status` before the restart did not show the import: it listed the modified
`config.yaml`, `settings.py` and `winnie-phone` files, but `main.py`'s new
import appeared in the same window; nothing in the tool output said "this tree
cannot import".

## Check before restarting a shared service

1. `git status --porcelain` — any modified/untracked file that is not yours is
   someone else's in-flight work, and the restart will run it.
2. Pre-flight the import with the service's own interpreter, before stopping the
   old process:

   ```bash
   cd /home/catroll/Projects/Mine/winnie
   apps/api/.venv/bin/python -c "import winnie_api.main" && echo import-ok
   ```

   A `ModuleNotFoundError` here costs nothing; the same error after the restart
   costs the service.

## Recovery

Install the missing editable package the way the app's own pyproject declares
it, then restart and verify health:

```bash
UV_CACHE_DIR=/home/catroll/Projects/Mine/winnie/.cache/uv \
  uv pip install --python apps/api/.venv/bin/python -e packages/winnie-contacts
systemctl --user restart winnie-api.service
curl -s -m 5 http://127.0.0.1:8000/healthz   # {"status":"ok",...}
```

Measured on 2026-12-15: the API was unavailable for about 80 seconds. Note that
`uv pip install -e` restores the import without touching `uv.lock`; a full
`uv sync` would rewrite the lockfile the other session is holding.

## The generalisable part

A restart in a shared worktree is a public action: it promotes every
uncommitted change in the tree, including other sessions' unfinished ones. Do
not restart to apply your own small change without a cheap pre-flight of the
entry point — and know the install command that fixes a missing editable
package before you take the old process down.
