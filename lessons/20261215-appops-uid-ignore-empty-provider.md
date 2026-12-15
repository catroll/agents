# A granted permission can still read nothing: check the AppOps UID mode

**Signal.** An app gets zero rows from `CalendarContract`/`ContactsContract`
while `adb shell dumpsys package <pkg>` shows the permission `granted=true` and
`adb shell content query` (shell, same provider) returns every row. Nothing
throws: the provider answers with an empty cursor.

Observed 2026-12-15 on a Huawei TAS-AL00: the Winnie app read `0 calendars` and
`0 contacts` for weeks although `READ_CALENDAR`/`READ_CONTACTS` were granted.

**Cause.** AppOps had the *UID* mode set to `ignore` for those operations, which
the ROM (an app "control centre"/guard) applies without touching the package
grant. The provider then hides data instead of denying the call, so the app
cannot distinguish "no data" from "not allowed".

**Check.**

```sh
adb shell appops get <pkg> READ_CALENDAR      # prints "Uid mode: ...: ignore"
adb shell appops get --uid <pkg> READ_CALENDAR
```

`ignore` there is the answer even when `dumpsys package` says granted.

**Fix (debug/test; the ROM's guard UI is the durable one).**

```sh
adb shell appops set --uid <pkg> READ_CALENDAR allow
adb shell appops set <pkg> READ_CALENDAR allow
```

Repeat per operation (`READ_CONTACTS`, `WRITE_CALENDAR`, ...). Removing the app
from the vendor's guard list did not clear the AppOps mode; a full uninstall and
reinstall gave a new UID whose mode was also `ignore` until set explicitly.

**Second-order damage worth designing against.** The app treated "the lookup
returned no rows" as "the calendar does not exist" and created another one on
every sync run: 25 duplicate `WLB 计划` calendars, each with the same events.
Two rules prevent it:

- a created object's id belongs in the app's own storage and is trusted until a
  write to it fails; a blind reader must not trigger creation;
- before creating, distinguish "nothing exists" from "the reader sees nothing at
  all" (here: count rows the provider returns at all, not just the match).

Removing the owning account purged all 25 calendars: the provider deletes an
account's calendars on account removal, so uninstall + reinstall was the clean
repair.

## Correction (same evening, after the second install)

Setting the AppOps mode back to `allow` **while the app stayed in the vendor's
restricted standby bucket did not restore the reads**: `appops get` showed a
plain `allow`, the app still read `0 calendars` / `0 contacts`, and
`am set-standby-bucket <pkg> active` was refused (bucket stayed 5).

What fixed it was the owner removing the app from the vendor's control centre
(应用管控中心) for *that install*: the standby bucket went 5 → 10 and the AppOps
UID mode went `ignore` → `allow` in the same action, and the very next loop read
`131 rows, 6 calendars` / `601 contacts`.

Two lessons from that:

- the guard's real gate is the **restricted standby bucket**, not the runtime
  grant and not the AppOps line alone; check all three
  (`dumpsys package … granted`, `appops get … Uid mode`, `am get-standby-bucket`)
  and prefer the vendor UI that clears them together;
- each sideload install re-asks the "risk/control centre" question, so after
  every install re-check `am get-standby-bucket` before concluding the app is
  broken. An app that answers empty from a provider while a shell query sees
  rows is the fingerprint.
