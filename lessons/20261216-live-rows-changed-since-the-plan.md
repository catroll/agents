# A data plan built on an earlier read: re-read the rows immediately before writing

Learned 2026-12-16 in the Winnie checkout.

## What happened

At 22:25 a read of `data/winnie.db` showed one physical phone ("TAS-AL00") as two
`phone_devices` rows, and a merge plan was written from it. By the time the plan
was approved (00:04) the older row and all of its records were already gone: the
API journal holds no `DELETE`, neither this session nor its subagents wrote the
file, and this session's own backup taken at 00:05 already lacked the row. The
planned "merge the two rows" step was a no-op, and the records the merge was
meant to preserve (91 calls, 2 contacts, 367 notifications, 3 commands) exist
now only in a 13:30 backup.

## The check

- A read a plan depends on is a snapshot with a time on it. Immediately before
  the write, repeat the identifying read and compare: row ids, row counts, and
  the rows you intend to touch. If it differs, re-plan instead of running the
  old command.
- Take the backup in the same step as the write, not minutes earlier.
- Shared live state changes without your turn: another session, the owner, or a
  running service can write the same database. "Nothing in this conversation
  wrote it" is not evidence that nobody did.

## Negative result

`scripts/merge-phone-devices.py --dry-run` against the live database after the
change prints `no duplicate device rows found`. The tool is correct; the world
moved. A no-op dry run is a signal that the plan is stale, not that the tool is
broken.
