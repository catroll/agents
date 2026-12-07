# `create_all` databases have no Alembic version, so `upgrade head` cannot run

## Signal

```
$ python -m alembic current
1e9c3d5a7b42
$ python -m alembic upgrade head
... CREATE TABLE error_incidents ...
sqlite3.OperationalError: table error_incidents already exists
```

The schema already held the tables of two revisions *after* the one the version
row named.

## Cause

An app that calls `Base.metadata.create_all()` on startup builds every table
from the current models and never touches `alembic_version`. The schema follows
the code; the revision marker stays where it was, often several revisions
behind. Any later `upgrade` then replays `CREATE TABLE` for tables that exist.

## Rule

Never run `upgrade` against a database whose `alembic current` disagrees with
its actual tables. Instead:

1. `.backup` the database (SQLite) or snapshot it.
2. Rehearse on a **copy**: point the migration config at the copy, `stamp` the
   revision whose `op.create_table` calls match the tables that exist, then
   `upgrade head`.
3. Only then repeat the stamp and upgrade against the live file.

Picking the stamp revision: list `alembic heads`, walk `down_revision` back to
`current`, and compare each revision's `create_table` calls with the real
schema; stamp the newest revision whose tables are all present.

## Negative result

Reading `alembic current` and trusting it is what caused the failure; a
successful `create_all` at startup had silently hidden the drift for two
revisions.

The worked example, with the exact commands used on this host, is in the Winnie
repository: `docs/lessons/20261208-alembic-stamp-before-upgrade.md`.
