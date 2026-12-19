# DAVx⁵ inserts a new local calendar on every sync

## Trigger

A CalDAV client on Android (DAVx⁵) adds the account, lists the collections,
but no event ever syncs — and
`content query --uri content://com.android.calendar/calendars` shows one more
row with the collection's display name after every refresh:

```
Row: 4 _id=5, _sync_id=NULL, account_name=winnie, calendar_displayName=WLB 计划
Row: 5 _id=6, _sync_id=NULL, account_name=winnie, calendar_displayName=WLB 计划
```

## What it means

DAVx⁵ maps one remote collection to one `CalendarContract` row and finds it
again by `_sync_id` (its own collection id). If the row it inserts cannot be
found — the column comes back `NULL`, or the provider returns a different row
than the one written — the next pass inserts another row, and the calendar sync
itself never starts. On the server side this looks like repeated
`PROPFIND /` + `PROPFIND /winnie/` discovery with no `calendar-query` at all.

The client is not at fault when the same build works on another handset.

## Checks, cheapest first

1. Count rows per pass instead of reading one:
   `adb shell 'content query --uri content://com.android.calendar/calendars --projection _id:_sync_id:account_name:calendar_displayName'`
   A growing count with no events is this failure.
2. Read `_sync_id` on those rows. `NULL` means the insert did not persist the
   key; a stable number (e.g. `3`) means the app wrote it but the lookup still
   misses — either way the provider mapping is the suspect.
3. Prove device-vs-build in one step: install the *same* package on a handset
   whose calendar syncs, and add the same account against the same server. If it
   works there, stop swapping builds on the broken handset.
4. Rule out the cheap causes before the provider: grant
   `READ/WRITE_CALENDAR` + `READ/WRITE_CONTACTS` **before** the account;
   `cmd netpolicy add restrict-background-whitelist <uid>`;
   `cmd deviceidle whitelist +<package>`.

## What did not help (TAS-AL00, HarmonyOS 12, 2026-12-15)

- Two builds: F-Droid `at.bitfire.davdroid 4.5.22-ose` (rows carry
  `_sync_id=3`) and AppGallery `com.cozyla.davx 1.0.0.2025070219` (rows carry
  `_sync_id=NULL`). Both looped.
- `pm clear` + a fresh account, deleting the duplicate rows, a reboot, both
  toggles off/on, and the two whitelists above.
- The same AppGallery build syncs normally on NAM-AL00 with the same account and
  server, so the account, password, permissions, network and Radicale were not
  the problem.

## Cleanup that works

Uncheck every collection first (the insert stops, verified with three 20 s
counts at zero), *then* delete the rows and the account:

```bash
adb shell am force-stop <package>
adb shell 'content delete --uri content://com.android.calendar/calendars --where "_id>=5"'
```

`content delete --where "account_name='winnie'"` fails: the phone shell strips
the inner quotes and the provider compiles `account_name=winnie`. Quote the whole
`--where` argument for `adb shell`, or delete by `_id`.
