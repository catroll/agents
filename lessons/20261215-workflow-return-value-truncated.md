# A `workflow` return value is truncated at ~50 KB, and so is its spill file

## Signal

```
workflow "classify-lessons" completed (8 agents).
Return value:
{ ... "confidence": "high" }, { "file": "20261214-playwright-browser-build-mismatch.md", ... },
… [truncated: 13321 more characters]

(Omitted 483 bytes. Full formatted result stored at: /tmp/dsh-spill-…/…-workflow.txt)
```

The notice offers the spill copy as the full result. That file was 50,101
bytes and ended with the same `[truncated: 13321 more characters]` marker, so
`json.loads` failed at char 50,001 — the agents' output for roughly the last
60 items of a 233-item survey was gone.

## Cause

The workflow tool caps what it shows and what it spills at about 50 KB. The run
succeeds, the agents finish, and nothing reports an error — the payload is
simply cut. A structured return of one object per item (file, project, Chinese
line, evidence, confidence) crosses the cap at a few hundred items.

## Rule

- Return only what the caller needs, in the most compact shape: one line per
  record (`file|project|text`), or counts plus the exceptional items.
- Keep per-item objects for small fan-outs only. For a large survey, have the
  agents write their block into a workspace file and return the path, or run
  one phase per slice so each return stays well under the cap.
- Check the returned length before trusting it: a `return` that ends in
  `[truncated: …]` or a spill file that fails `json.loads` means the data never
  arrived; never parse it as if complete.

## Negative result

Re-running the same 233 files with a re-worded prompt cost another ten minutes
and changed the verdicts (71 project assignments, then 18), so a truncated
return is not just lost time — it costs the consistency of the result.
