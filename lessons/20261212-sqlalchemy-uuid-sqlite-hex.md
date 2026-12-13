# A dashed UUID from the API never matches a raw SQLite DELETE

Date: 2026-12-12

## Symptom

Verifying a new admin endpoint: the API returned a session `id` as
`4c365b8f-cb10-4fde-92dd-589bc0dbadeb`, so the cleanup was
`DELETE FROM auth_sessions WHERE id = '4c365b8f-cb10-4fde-92dd-589bc0dbadeb'`.
SQLite reported `rowcount 0`, the row was still there, and the endpoint kept
returning the session. A single trailing `SELECT id` showed the stored value:
`4c365b8fcb104fde92dd589bc0dbadeb` — 32 hex characters, no dashes.

## Rule

- SQLAlchemy's `Uuid` type on SQLite stores the UUID as 32 lowercase hex
  characters. The dashed string is only its Python/JSON representation. Raw
  `WHERE id = '<dashed uuid>'` matches nothing and, for a DELETE or UPDATE,
  fails silently with `rowcount 0`.
- When verifying or cleaning up by hand, compare the stored form: strip the
  dashes (`str(uuid).replace("-", "")`) before writing raw SQL. When the API
  returns the id, it has already been formatted back with dashes.
- Do not read `rowcount 0` as "the row was already gone" on a UUID key: print
  the column first. A mutation that matches nothing is indistinguishable from
  a no-op success in almost every caller.
- Prefer letting the ORM/service do the delete when one exists; this only bites
  ad-hoc `sqlite3` verification queries.

## Check

`SELECT id FROM <table> WHERE <key> = ?` with both spellings, or
`WHERE id = ?` using `uuid.UUID(value).hex`; for a cleanup assert
`rowcount == 1` before proceeding, not after.
