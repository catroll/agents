# A shell helper that reuses the caller's `tmp` deletes the caller's file

Trigger: `diff -u /tmp/tmp.XXXX: 没有那个文件或目录` right after a function that
prints a composed file, or any "the file I just created is empty/missing" in a
script whose helpers also call `mktemp`.

## What happened

`scripts/install-caddy-snippet.sh diff` did:

```sh
tmp=$(mktemp)
compose >"$tmp"          # compose() itself did: tmp=$(mktemp) ... rm -f "$tmp"
diff -u "$live" "$tmp"
```

Bash function scope is dynamic, not local: `compose`'s `tmp=$(mktemp)` reassigned
the caller's variable, and its `rm -f "$tmp"` deleted the file it had just
created. The caller then asked `diff` about a path that no longer existed, and
`set -e` turned the empty output into `make caddy-diff` reporting nothing useful
(it printed only the diff error).

## The generalisable rule

A helper that allocates or deletes a temp path must not use a name the caller
also uses: give it `local` **and** a distinct name (`composed`), and delete only
that. Bash's `local` alone would have fixed this one (the caller's `tmp` would
stay untouched), but distinct names also keep the intent readable when the
caller passes its own path in.

Check the negative case per script, not per review: run the dry-run action
(`diff`, `render`) and confirm it prints a real diff or "up to date" — not a
bare `diff:` error line, which `|| true` hides.

## Evidence

`tools/info-panel/scripts/install-caddy-snippet.sh`, fixed 2026-12-05 by
renaming the composer's variable to `local composed`; `make caddy-diff` then
printed the expected 35-line addition instead of a missing-file error.

## Related

- `20261205-eqr-ops-caddy-trap.md` — the same install path exits non-zero after
  writing the file; there the fix is comparing the live file instead of trusting
  the exit code.
