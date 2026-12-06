# When a DB and a directory tree both describe the data, purge by manifest

Date: 2026-12-04 | Cross-ref: woody `docs/lessons/20261204-maildir-purge-by-manifest.md`

## Symptom

Preparing a "delete everything older than 7 days" purge over Maildir plus its
SQLite index: 36 570 files on disk, 26 838 index rows, 9 872 files had no row
long before the purge. A time-predicate delete on both sides would leave rows
pointing at missing files and could drop the row of a message delivered between
the two statements.

## Rule

- Build one NUL-delimited list from the filesystem (`find … -print0`), delete the
  files from that list, then delete index rows with the same list
  (`where path in (…)`, chunked). The list is the contract; the two stores never
  have to agree on a clock.
- Do not delete with a predicate on each side: file mtime, filename epoch and a
  header timestamp are three different clocks, and an insert landing mid-operation
  makes the sets diverge.
- Snapshot the index before touching it (`sqlite3 db ".backup '…'"`, online-safe)
  and keep the list (path, size, mtime, plus subject/from for the record) as the
  audit trail — deletion of the files themselves is not reversible.
- Verify: old files = 0, remaining files = remaining rows, `pragma quick_check` ok,
  and one real insert after the operation still gets indexed.
