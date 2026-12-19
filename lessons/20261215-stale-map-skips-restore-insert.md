# A restore op is silently dropped when an id map outlives the row

Trigger: the owner deleted a phone event whose uid the host still mapped; the
host answered the next sync with a `create` (restore) op, and the app skipped
the insert instead of restoring the event.

## What happened

`applyCalendarOps` guarded a re-offered `create` by looking the uid up in the
local `event_id -> uid` map:

```kotlin
val existingId = uids.entries.firstOrNull { it.value == op.uid }?.key
```

That answers "is this uid known", not "does the row exist". The owner's deletion
left the map entry behind (the prune runs after the ops are applied), so the
guard fired, the insert was skipped, and the run still reported the op as
applied. The host advanced its baseline for a uid the phone did not hold: both
sides believed the event existed, the phone had nothing left to send, and the
host had nothing left to offer, so no later run could notice.

## Rule

An idempotence guard must confirm the **target still exists**, never merely that
an identifier is mapped. A mapping outlives the row it names whenever a delete,
a provider tombstone, a delayed prune or a failed provider write is involved.

Pass the set of ids that actually exist into the guard and test both halves:

```kotlin
presentEventIds: Set<String>                       // managedEventIds(calendarId)
uids.entries.firstOrNull { it.value == op.uid && it.key in presentEventIds }?.key
```

## Check that catches it next time

A unit test with a stale mapping and an empty presence set: the create must
insert, the map must gain the new id, and the op must be confirmed with it —
`apps/android/app/src/test/java/dev/winnie/app/calendar/CalendarOpsTest.kt`,
`aCreateForAStaleUidRestoresTheRow`.

## Negative result recorded

Without the presence check the test fails with `expected 1 but was 0` on
`applied.created` and `writer.inserted.size == 0`, while `applied.confirmed`
still holds the op — the run reports success and the two sides diverge with no
error anywhere.

Board copy: WN lesson `20261215-stale-map-skips-restore-insert.md`.
