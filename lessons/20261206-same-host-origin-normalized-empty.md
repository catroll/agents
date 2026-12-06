# Same-origin form posts are rejected because the Host fallback normalises an origin, not a host

Trigger: a CSRF-protected form POST from the page's own host is refused with
`forbidden: cross-origin request`, the log line shows
`rejected cross-origin mutation ... origin="http://127.0.0.1:8797"`, and
`auth.allowed_origins` lists only the public URL.

## What happened

certmon's origin check had the usual fallback: accept an Origin whose
`scheme://host` equals the request's own host when the allow-list misses. It
was written as:

    host := normalizeOrigin(r.Host)
    return origin == "https://"+host || origin == "http://"+host

`normalizeOrigin` parses a URL and deliberately returns `""` for anything
without `"://"`. A `Host` header never has a scheme, so `host` was always empty
and the fallback was dead code. The allow-list entry (`https://certmon...`)
could not match a request to the loopback listener either, so every Origin-
carrying POST from the host itself was refused. The same shape had already
been fixed in `tools/info-panel` ("accept an opaque Origin when the browser
says same-origin").

## The rule

- A normalisation helper has one input shape. If it requires a scheme, do not
  feed it a `Host` header; compare `origin == scheme + "://" + strings.ToLower(r.Host)`
  directly, or write a separate `normalizeHost`.
- The bug hides behind an allow-list: in production the proxy's public origin
  matches, so only loopback/curl and a not-yet-listed host expose it. Test the
  fallback explicitly — allowed loopback `http`/`https`, another port and
  another host rejected — with a request whose `Host` is set independently of
  the URL, as `httptest` does.
- When a second project copies the check, copy its test too; the first project
  had already paid for this bug.

## Evidence

certmon: before the fix `POST /runs` with cookie, token and
`Origin: http://127.0.0.1:8797` returned 403 (`rejected cross-origin mutation`);
after it, 303 to `/runs/1` and the check ran. Commit `46e9622` adds
`TestOriginPolicy` covering the four cases.

## Related

- `20261206-csrf-token-page-source.md` — the other half of this flow: read the
  token from a page that renders a form.
- `tools/info-panel` commit `16aedc175` — the same fix in the other project.
