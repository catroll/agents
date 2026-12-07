# Backticks inside a double-quoted shell argument execute

2026-12-07, closing a board task with `eqr-task done … --note "…"`.

## Signal

The task comment read:

```
2026-12-07 14:36 完成： 未登录 302 到门户、 为新域名 … Usage: scripts/install.sh
Actions: install …
```

The `URL` and `frontend_url` fragments were gone, and a help text had been
pasted into the comment. The command exited 0; the damage is only visible by
reading the stored value.

## Cause

The note was double-quoted and contained `` `https://todo…` `` and
`` `frontend_url` ``. In `sh`, backticks inside double quotes are command
substitution: the shell tried to run `https://todo…` (error), ran
`scripts/install.sh` (printing its usage into the string), and substituted the
empty output for the rest. `$(…)` in the same position would do the same.

## Check next time

- Any CLI argument that carries prose with backticks, `$` or `"` goes in a
  **single-quoted** string, a heredoc, or `--file`/`--desc-file`. Never
  double-quote markdown.
- After writing content through a shell command, read one record back
  (`eqr-task show <key>`) and confirm the text arrived intact — exit 0 only
  proves the shell and API accepted what was left of the argument.
- Prefer the CLI's file input for long markdown (`--desc-file`, or a Python/API
  call) rather than a shell string.
- `set -o noexec`-style guards do not help here; the fix is quoting.
