# Deleting index entries by their trailing anchor misses the ones with an annotation

## Signal

Removing 82 lessons: a sweep that dropped every INDEX line whose last token was
one of the file names reported "81 lines dropped, 164 kept" — one short, and
nothing failed. The missing one ended with an annotation instead of the file
name:

```
- `alembic current` reports an older revision … : `20261208-alembic-stamp-before-upgrade.md` (project-specific, kept in the Winnie repo)
```

The deletion itself then reported "82 files removed", so both counts looked
plausible while one line still pointed at a file that no longer existed.

## Cause

The matcher was "the subject file name is the last token of the line". Any entry
carrying a trailing note — `(project-specific, kept in the X repo)`, `(fixed
2026-12-06 …)`, em-dash commentary — fails that test and survives silently.

## Rule

- Match the identifier anywhere in the record, not only at the end.
- Verify by **absence**, not by the number removed: for every deleted id, search
  the whole table and assert zero hits, then assert every remaining record still
  resolves to an existing file.
- Keep the two checks separate — "dropped 81 of 82" tells you a count matched,
  not which record was missed.

## Negative result

The first pass had no absence check and passed; only the follow-up "which files
have no line?" assertion surfaced the survivor. Checks that count successful
removals cannot catch an entry that was never selected.
