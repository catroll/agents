# A scripted code edit that does not match changes nothing and still exits 0

Trigger: a `python3 - <<'PY'` / `sed` / `perl -pi` rewrite of Go or shell
source that "ran fine" but the behaviour did not change — or a multi-file
script that silently applied the first two files and skipped the third.

## What happened (2026-12-05, info-panel)

Three separate no-ops in one afternoon, all with exit status 0:

1. A script added JSON tags to `providerUsage` — the replacement text still had
   the pre-gofmt spacing, so `str.replace` found nothing and the file was
   written back unchanged. `go build` passed (tags are optional), so the API
   kept emitting `{"Key": ...}` for weeks of turns until a later feature
   noticed.
2. A script tried to rewrite `chromeFor` including the comment line above it;
   that comment had been moved earlier, so the whole replacement was skipped —
   while the `page.go` edit in the same script had already been written.
3. The same script aborted on its third file, leaving files 1–2 edited and 3
   untouched: a half-applied change that compiles.

## The rule

- Every scripted replacement asserts its anchor: `assert old in s, "<what>"`.
  Without the assert, `replace()` is a no-op that looks like success.
- After a multi-file script, verify the *effect* in every file (grep for the
  new identifier, then run the build) — one grep on one file proves nothing.
- Prefer the `edit`/`apply_patch` tool for a source edit: it matches literal
  context and fails loudly. Reach for a script only when the edit is
  repetitive or generated, and treat the assert as part of the edit.
- The behavioural test is the backstop: the tag bug survived `go build`, the
  lost `Source` field survived the renderer, and both were caught only by a
  test that asserted the field (`TestUsagePanelMergesStoredDays`,
  `TestProgramsPageRendersFully`).

## Evidence

`tools/info-panel`: `providerUsage` tags absent from HEAD even though the edit
"ran"; `TestUsagePanelMergesStoredDays` failed with `history days = 0` when the
merge dropped `Source`; `make check` green before each no-op because Go does not
type-check struct tags or template calls.

## Related

- `20261121-doc-script-anchor-abort-loses-edits.md` — the same failure mode in
  a documentation script.
- `20261205-template-error-truncates-200.md` — the other silent failure found
  the same day: output truncated after the status code was sent.
