# rsync `--max-size` skips a file but the `--stats` totals still include it

Date: 2026-12-04 | Cross-ref: woody `docs/lessons/20261204-rsync-max-size-silent-skip.md`

## Symptom

`rsync -a --stats --max-size=10M src/ dst/` printed

```
Number of files: 213 (reg: 164, dir: 49)
Number of regular files transferred: 0
Total file size: 16,217,508 bytes
Total transferred file size: 0 bytes
```

A script that parsed the first pair reported a 16 MB sync of 213 files while the
destination held 163 files and one 14.17 MB message was missing.

## Cause

`--max-size` excludes a file from the transfer, not from the file list.
`Number of files` / `Total file size` count the list; only
`Number of regular files transferred` / `Total transferred file size` describe
what moved.

## Rule

- Parse the "transferred" lines, and surface `bytes_skipped =
  total_file_size - transferred_size` as its own field; a skip must not read as
  success.
- Prefer a measured byte budget (`--dry-run --stats`) over `--max-size` as a
  guard, and treat silent message loss as a failure rather than policy.
- Test the parser against a captured stats block that contains a skip.
