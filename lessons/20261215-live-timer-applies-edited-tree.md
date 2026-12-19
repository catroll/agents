# A live oneshot timer runs the working tree, so every tick is an apply

**Signal**: you edit the script a `systemd --user` timer executes
(`ExecStart=…/scripts/<x>.py`), then run it manually to plan the change and it
reports "0 changed" — the tick that fired while you were editing already applied
it. Worse case: a multi-file change is not atomic, so a tick between two saves
runs a mixed tree (new table, old caller).

**What happened (2026-12-15)**: `winnie-pim-sync.timer` runs every 5 minutes.
While `phone_mirror.py`, `pim_sync.py`, `scripts/pim-sync.py` and the config were
being edited, the 20:15:30 tick ran the new code and performed the migration
(`updated 20`, `mirror updated 60`). The manual `--apply` afterwards reported 0
changes and looked like nothing had happened; the per-calendar counts showed the
work was already done.

**The rule**: a unit whose `ExecStart` points into the checkout is a live
consumer of your edits — every tick is an apply of whatever is on disk. Treat a
periodic bridge as running code, not as a batch job you control.

**What to do instead**:
- `systemctl --user list-timers <unit>` first; `systemctl --user stop <timer>`
  (stopping the *timer*, not the service) before editing, then run it once by
  hand, inspect, and start the timer again.
- If it must stay armed, land the change as one atomic write that gates the
  rest, and make the new path a no-op until its caller is updated.
- After any edit, read the journal for the tick that may have applied it before
  concluding the code did nothing: `journalctl --user -u <unit> -n 30`.

**Negative result worth keeping**: the tick here was harmless because every
edited file happened to be saved in time. That is luck, not a design; the
counts, not a "0 changed" summary, are what told the truth.
