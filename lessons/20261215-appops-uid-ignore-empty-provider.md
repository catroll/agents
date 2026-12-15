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
