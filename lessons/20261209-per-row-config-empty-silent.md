# A user names one row; an aggregate check cannot prove that row works

Trigger: the user says "the start/stop buttons still do not show under
`TOTP Authenticator`". The feature works and the page renders 23 buttons, so a
count looks fine — but the named row shows nothing.

Cause: the feature is per-row and lives in a data column. `01-个人.csv` had
`TOTP Authenticator,…,项目,` — the `service` column empty — so that row
produced no status badge and no action button. Everything else in the system
was healthy: the template renders buttons for every declared service, Caddy
injects the identity, and the previous CSS-visibility fix removed the other
reason a button could be invisible. Aggregate evidence ("23 badges, 23
buttons, `make check` green") passed while the row the user cared about was
empty.

Check, in this order:

1. Read the named row's data, not the dataset summary. Print the parsed fields
   of that one record and its feature column; an empty column is the answer.
2. Prove it on that row specifically: extract the row's HTML/record and assert
   the element exists there, instead of `strings.Count` over the whole page.
3. Seed the feature for that row and re-verify the same row.
4. Add a data check if the omission is a mistake rather than a choice: here
   every row whose URL is on the local `*.eqr.hosts.d3v.cn` domain should
   declare a `service`, so a new local app cannot land without one.

The same shape appears whenever a per-item feature is driven by an optional
column (tags, owner, color, handler name): the item renders in a degraded but
valid state, so nothing errors and no aggregate count changes.

Seen in `tools/homepage`: `TOTP Authenticator` shipped without `service`, so
the row had no controls even after the buttons were made visible without hover
(the earlier fix is in `20261209-dom-controls-opacity-hover.md`). A related
trap was that a newly declared service stayed invisible until the next status
poll because the page skips services with no cached status; `SetRefs` now
refreshes once in the background when the set grows.
