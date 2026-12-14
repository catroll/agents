# A failing EXIT trap turns a passing verification into exit code 1

A serve-and-curl verification printed every expected 200 and every expected
field, yet the tool reported exit code 1. The script looked like this:

```bash
set -e
python -m app serve & pid=$!
trap 'kill $pid 2>/dev/null' EXIT
...
kill $pid 2>/dev/null
wait $pid 2>/dev/null || true
echo "all checks passed"
```

The foreground `kill` stops the server; the EXIT trap then kills an already
dead PID, which fails, and that failure becomes the script's exit status even
though every check passed.

Check: when a script prints all-ok but exits non-zero, inspect the EXIT trap
before the test logic. Guard cleanup explicitly (`trap 'kill $pid
2>/dev/null || true' EXIT`) and print `$?` right before exit when the exit code
is part of the evidence.

Seen 2026-12-14 in the juanshui end-to-end serve check; the pricing check
itself was 7/7 and the failure was purely the trap.
