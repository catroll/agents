# A dry-run exit 0 can still mean the adapter parsed nothing

## Trigger

A platform sync `--dry-run` returns exit 0 and `action=would-create`, but the parsed
resume has empty `name`/`title` or zero sections because the response shape is
different from what the adapter expects. A common case is an API that returns a
string field (Markdown or a JSON-encoded string) instead of the expected object.

Example: Liepin `/mcp/get-resume` returned `{"errCode":0,"data":{"result":"## ..."}}`
where `result` is Markdown. The first dry-run passed with exit 0 but `name_present`
and `title_present` were both false.

## Check

- Treat exit code alone as insufficient for a sync smoke test. Assert at least one
  identity field (`name` or `title`) and expected section counts.
- Inspect the top-level and nested response keys/types before mapping fields.
- If a field is a string, attempt JSON decode only when it looks like JSON; otherwise
  preserve/parse the text deliberately rather than silently ignoring it.
- Save raw responses only in a private temporary directory and remove them after
  extracting the shape and counts.

## Evidence

2026-12-18 Liepin real-token GET returned HTTP 200 with `errCode=0` and `data.result`
Markdown; after adding the Markdown parser, `--dry-run` returned `would-create` with
3 work entries, 3 projects, 1 education entry and 3 expectations; `make check` ran
65 tests OK; commit `c3298f2c6`.
