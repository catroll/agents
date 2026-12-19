# Browser capture can miss SPA routes and XHR responseType=json

Learned 2026-12-19 while debugging why the Lagou resume page showed no capture.

## What happened

The extension matched only the final resume URL and the XHR hook read only
`responseText`. Lagou is a client-side app and can reach the resume route by
SPA navigation; an XHR response with `responseType = "json"` also has an empty
`responseText` and the JSON object is in `xhr.response`. Either case produces
"no capture" while the page looks fine.

## Check

- Match the app-level path (for Lagou `/wn/*`, for Maimai `/profile/*`, for BOSS
  `/web/geek/*`) so the hook is already installed before SPA route changes; keep
  the background's exact resume-page check so unrelated pages cannot store data.
- In the XHR hook handle `responseType === ""`, `"text"`, and `"json"`; for JSON
  use `JSON.stringify(xhr.response)` and ignore `null`.
- Surface "page detected but no response yet" separately from "page not
  supported" in the popup; that tells you whether injection or endpoint matching
  is the failing half.
- Verify with a fixture that uses `XMLHttpRequest` + `responseType = "json"`, not
  only `fetch`.
