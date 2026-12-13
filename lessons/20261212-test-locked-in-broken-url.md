# Test asserts a generated URL, production 404s: the test locked in the bug

## Symptom

The reader's live log showed a 404 for every relative image:

```
{"msg":"request","method":"GET","path":"/raw/r/work/2026/Q4/12/20261208-nile/nile-4.png","status":404,...}
```

Yet `go test ./...` was green. The unit test asserted the exact wrong string:

```go
if !strings.Contains(out, `src="/raw/r/docs/img/a.png"`) { ... }
```

The renderer built `/raw/` + the full page path, so `/r/<root>/…` became
`/raw/r/<root>/…`. The raw route's first segment is the root name, so it looked
up a root named `r` and 404ed. The test compared against the same expression
that produced the value, so it certified the bug.

## What to do

- A URL assertion proves the builder, not reachability. When the page emits a
  URL for the browser to fetch, drive it through the real router and assert the
  response: status 200 and the expected `Content-Type`.
- Prefer extracting the URL from the rendered HTML (`<img src>`), then
  `GET` it with the same handler. That crosses the namespace boundary the
  string test skips.
- When two URL spaces share a name (`/r/<root>/…` pages, `/raw/<root>/…` raw
  files), test the crossing: the page URL's root segment must reappear as the
  raw route's first segment, not be carried along.
- Also fetch the byte stream and compare with the source file when a mismatch
  can be silent (wrong file served, different root).

## Negative result to keep

Both broken and fixed behaviour looked fine from HTML alone; the only signal
was the 404 in the server log and an empty response for the image URL. A
markup-only test cannot produce that signal, so add the fetch whenever a
rendered attribute is a URL the server is supposed to serve.
