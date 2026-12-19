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

## Variant: a fresh `If-Match` does not make a stale plan safe

2026-12-16, Contact contacts API. A sibling session derived 558 `name` patches
at 00:26, then applied them at 00:43. Its writer did the "polite" thing — `GET`
a fresh `ETag` immediately before each `PATCH`, retry on `412`. It still wiped a
field written at 00:39: the patch body for `蔡宇彤` carried `nickname: ""` from
the 00:26 read, and a current `ETag` only proves *nobody wrote since your read*,
not that *your patch body is current*. `If-Match` closes the write-write race and
leaves the read-modify-write staleness wide open.

- The check is on the patch content, not the version token: re-derive the patch
  (or at least re-read the fields it sets) in the same step as the write. A plan
  older than the last write to the same rows is stale no matter how fresh its
  `ETag`.
- Any batch that sets a whole sub-struct (`name`, `organization`, `tags`) will
  revert every field inside it that another writer touched since the snapshot;
  recreate the field list, or patch the single sub-field.
- After a batch runs, verify the fields *you* wrote elsewhere still hold — the
  lost edit was one `GET` away, and the batch's own success output showed
  nothing.

## Negative result

`scripts/merge-phone-devices.py --dry-run` against the live database after the
change prints `no duplicate device rows found`. The tool is correct; the world
moved. A no-op dry run is a signal that the plan is stale, not that the tool is
broken.

In the Contact variant the batch printed `APPLIED: ok=558 fail=0`; every request
succeeded and the lost `nickname` was invisible in that summary. Success counts
are not a post-condition — compare the fields you own after the run.
