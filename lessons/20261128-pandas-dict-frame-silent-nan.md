# A DataFrame built from dicts with another `columns=` list is silently all-NaN

Symptom: `break_cycles()` rebuilt a frame as
`pd.DataFrame(rows, columns=["exporter", "importer", "quantity"])` while `rows`
held `{"source", "target", "value"}` dicts. Pandas matched the dict keys by
name, found none, and produced an all-NaN frame **without an error**. The run
still printed `Trade links: 149` and `Countries: 298` (298 distinct `NaN`
objects), `json.dumps` happily wrote `"name": NaN` into the output, and only
`Total quantity: 0.0 Mt` hinted that every number was gone.

Checks that catch it:

- After building a frame from records, assert the columns you will read are
  present and non-null: `df[["exporter", "importer", "quantity"]].notna().all().all()`.
- Before writing a generated artifact, assert the payload is finite —
  `math.isfinite(v)` for every numeric field — because Python's `json` emits
  bare `NaN`, which downstream JS parsers reject.
- Treat an aggregate of exactly `0` (or a node count equal to twice the link
  count) as a bug signal, not a small dataset: both numbers were in the log
  and both were wrong.

Same run, first failure and a separate lesson:

`ValueError: Usecols do not match columns, columns expected but not found:
['Partner Country', 'Reporter Country']` — FAOSTAT's bulk export renamed the
columns to `Reporter Countries` / `Partner Countries` and lowercased element
labels (`Import quantity`), so pinned `usecols` and exact element strings broke.
Resolve column names from the file header (accept both spellings), select
commodities by stable item code rather than display names, and match labels
case-insensitively. Probe enough of the file to see the real values: the first
3M rows already showed the header, but only a full scan proved which item names
exist for the target year.
