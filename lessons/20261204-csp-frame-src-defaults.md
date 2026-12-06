# `default-src 'none'` also blocks a page from framing its own iframe

Date: 2026-12-04 | Cross-ref: woody `docs/lessons/20261204-csp-frame-src-falls-back-to-default-src.md`

## Symptom

A local page with `Content-Security-Policy: default-src 'none'; style-src
'unsafe-inline'; img-src data:; form-action 'self'` rendered, but its `<iframe
src="/message/1/html">` stayed blank. Browser console:

```
Framing 'http://127.0.0.1:8097/message/1/html' violates the following Content
Security Policy directive: "default-src 'none'". The request has been blocked.
Note that 'frame-src' was not explicitly set, so 'default-src' is used as a fallback.
```

`curl` and unit tests passed: they checked the header prefix and the iframe tag,
not whether the browser could load the frame.

## Rule

- `frame-src` falls back to `default-src`; a strict `default-src 'none'` must
  list every resource the page loads: `frame-src 'self'`, `connect-src` for
  fetch/XHR, `font-src`, `media-src`, `script-src 'none'` where applicable.
- Test CSP by directive name (`"frame-src 'self'" in csp`), and load the page in
  a real browser at least once — CSP enforcement is invisible to HTTP clients.
- For a sandboxed iframe, keep the framed document's own CSP strict and separate
  (`sandbox; default-src 'none'; img-src data:`), so blocked remote images are a
  decision rather than a consequence of the outer policy.
