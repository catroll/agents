# A `?format=markdown` query was silently dropped by PATCH (and raw `<tags>` were eaten)

2026-12-07, the local Vikunja board.

## Signal

Every task description showed the markdown source literally (`**批次：**`,
`- `) instead of rendered formatting, although POSTing the same body with
`?format=markdown` produced proper `<p>`/`<ul>` HTML. No error was ever
returned: both writes answered 200/201.

## Cause

- Vikunja stores rich text as HTML and converts per request: `?format=markdown`
  on reads returns markdown, on writes converts markdown to HTML. Its PATCH
  endpoint is auto-synthesised from the PUT handler and **drops the query
  string**, so `PATCH …?format=markdown` stores markdown as literal text; only
  `PUT` honours it.
- Two more silent losses surfaced during the repair: goldmark's safe mode drops
  raw HTML, so a bare placeholder like `<dataDir>` (or a description that was
  already HTML) becomes `<!-- raw HTML omitted -->`, or an empty description.
  Again HTTP 200.

## Checks that catch this next time

- After changing how a rich-text field is written, read one record back **in the
  stored form** (DB or GET without `format`) and assert it contains the
  expected markup (`<p>`, `<ul>`), not just that the request returned 200.
- When one verb accepts a query parameter, test the other verb before assuming
  they share it: `curl -X PATCH …?format=markdown` then inspect storage.
- Keep angle-bracket placeholders inside backticks; add a pre-write guard that
  rejects `<[A-Za-z_][^>\s]*>` outside code spans and descriptions that start
  with `<p>`.
- Batch content migrations: compare counts and scan for `raw HTML omitted` /
  empty fields afterwards — the repair here found three damaged tasks only
  because of that scan.

The fix and its guards live in `tools/eqr-task/` (`RICH`,
`scripts/rich-text-apply.py`); the rule is in `~/.agents/AGENTS.md`.
