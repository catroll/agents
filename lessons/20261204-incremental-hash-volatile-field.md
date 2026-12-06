# Incremental sync keyed on a volatile counter silently refetches everything

Symptom: a "daily incremental" crawler ran ~40 minutes and made 152 network
requests every single day, even when nothing on the site had changed. It looked
healthy — `fetched=152 failed=0` — so nobody questioned it.

Cause: the change detector hashed the **entire list item**, and the list carried
`readingNum`, a page-view counter. Measured against the previous snapshot, all
152 items differed, in exactly one field: `readingNum`. The hash was doing its
job; the input was wrong.

The generalisable rule: an incremental hash over a remote object must be built
from a **declared allowlist of content fields**, never from the whole object.
Anything a server revises on its own schedule — view counts, `updated_at`
bumped by a cache write, ETag churn, ordering, `etag` of a rendered page —
turns the detector into an always-dirty one. And always-dirty fails *silently*:
the run reports success and the cost is invisible unless you time it.

The check that catches it: after two runs with no upstream change, assert the
second run performs **zero** fetches. If you have no such assertion, compare a
stored snapshot against the live one field by field and see which fields move
with nothing changed:

```bash
python3 - <<'EOF'
# print which fields differ between the local snapshot and the live list
for slug in set(new) & set(old):
    for k in new[slug]:
        if new[slug][k] != old[slug].get(k):
            print(k)
EOF
```

Related, worth knowing before optimising the wrong layer: the same endpoint
ignored `If-None-Match` and `If-Modified-Since` (always 200 + full body) and
did not gzip. Conditional requests and compression are the obvious first
optimisations and both were dead ends; only *not issuing* the request helped.
Measure whether the cheap path exists before building on it.

Also from the same fix: parsing `blogDirectory` as a list when the API returns
it as a JSON *string* iterated characters, so `isinstance(x, dict)` was never
true and a whole section silently never rendered. A guard that type-checks and
returns an empty result converts a schema change into a silent blank. Prefer
`json.loads`-with-fallback on both shapes, and assert the output is non-empty
for a known-good record in a test rather than trusting the code path.

See also: `docs/seo/ascblog/README.md` ("增量是怎么判断的").
