# A service unit with a missing ReadWritePaths path fails before ExecStart

Trigger: `systemctl --user status <unit>` shows
`Failed to set up mount namespacing: /path/.data: No such file or directory`,
the main process exits with `status=226/NAMESPACE`, and the unit restart-loops
without ever running the binary.

`ReadWritePaths=` paths are bind-mounted during namespace setup, which happens
**before** `ExecStartPre=`. If the path does not exist, systemd aborts the unit;
an `ExecStartPre=/usr/bin/mkdir -p …` cannot fix it, because that command never
runs. Deleting the app's data directory while the unit is stopped is enough to
trigger this.

Fix: give the application a path systemd owns and creates itself.

```ini
[Service]
StateDirectory=acme-webui
StateDirectoryMode=0700
Environment=ACME_WEBUI_DATA_DIR=%S/acme-webui
ReadWritePaths=%h/.acme.sh
```

`StateDirectory=` is created before the sandbox is applied and is added to the
writable set automatically; `%S` is `$XDG_STATE_HOME` (or `~/.local/state`) in a
user unit. Alternatively create the directory in the project's install script
and keep it out of `git clean` paths. Verify by deleting the directory, then
`systemctl --user daemon-reload && systemctl --user restart <unit>` and hitting
the app's health endpoint.

Related trap seen the same day: `systemctl --user enable --now <unit>` does not
restart an already running unit, so an installer that rebuilds the binary leaves
the old build serving. Installers must `enable` and then `restart`.

Evidence (2026-12-05, acme-webui):
`rm -rf .data` while the unit was stopped produced `status=226/NAMESPACE` with
`Failed to set up mount namespacing: /home/catroll/Projects/Mine/acme-webui/.data:
No such file or directory`; switching to `StateDirectory=acme-webui` started
cleanly and put the SQLite file at `~/.local/state/acme-webui/acme-webui.db`.

## Same trap, second form: the app rewrites its own config

`ProtectHome=read-only` (or `ProtectSystem=strict`) also makes the config file
read-only, so a UI that saves settings fails at runtime with

```
open /home/user/.config/app/.config-123456: read-only file system
```

while the unit is perfectly healthy. Any path the service writes - including the
directory holding the config file it rewrites in place - must be listed:

```ini
ReadWritePaths=%h/.local/state/app %h/.config/app %h/.acme.sh
```

Check it with a real write through the running service, not just a page load:
save a setting in the UI and confirm the file's mode and comments survived;
`curl -fsS /healthz` would have passed while every save failed.

Evidence (2026-12-05, acme-webui): the user unit listed only the state dir and
acme.sh's home; saving DNS credentials returned 303 with a flash error and the
journal showed `read-only file system` from the atomic write in the config
directory. Adding the config directory to `ReadWritePaths` fixed it, and the
save kept the file at 0600 with all 33 comment lines.
