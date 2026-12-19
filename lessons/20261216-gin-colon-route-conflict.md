# A second `prefix:verb` route on the same HTTP method panics gin at startup

**Signal.** `NewRouter` (or the first request after start) dies before serving:

```
panic: ':merge' in new path '/api/v1/contacts:merge' conflicts with existing
wildcard ':batch' in existing prefix '/api/v1/contacts:batch'
```

`go build`, `go vet` and every non-router test pass — the panic only happens when
the routes are registered, so it is a runtime failure, not a compile error.

**Cause.** gin (httprouter) scans a path segment for `:` and treats everything
from it to the segment end as a wildcard. `/contacts:batch` is therefore static
prefix `contacts` + wildcard `:batch`, and `/contacts:merge` is
`contacts` + `:merge`: two differently named wildcards in the same position of
the same method tree. Names differ, so gin refuses to merge them.

Different HTTP methods are **separate trees**, which is why
`GET /contacts:search` and `POST /contacts:batch` coexist happily, and why
`PUT /contacts:merge` would have been fine (no `PUT /contacts:x` sibling).

**Fix.**

- Prefer folding the new action into the existing custom method as a
  discriminator: `POST /contacts:batch {"action":"merge", ...}`. This also
  matches the repo's documented "one batch entry, `action` distinguishes" design.
- Or use a path with no colon (`/contacts/merge`), or a method whose tree has no
  `prefix:x` sibling.
- Route the response shape at the handler: a multi-input/single-output action
  (merge) returns its own payload instead of `{succeeded, failed, errors}`; the
  existing `action=get` branch already sets that precedent.

**Verification.** Any test that calls `NewRouter` proves registration (the panic
is at registration, not on first request). Add the new action to the OpenAPI
batch schema and examples; the repo's contract test is bidirectional and fails
on a route/spec mismatch.

**Negative result (2026-12-16, `~/Projects/Mine/contact`).** `POST
/api/v1/contacts:merge` panicked while `GET /contacts:search` +
`POST /contacts:batch` coexisted; renaming the verb does not help, only changing
the method tree or folding into the sibling does. Recorded as
`action=merge` on `POST /contacts:batch`, commit `14f8283`.
