# A content script file shared by MAIN and ISOLATED entries may not run in both worlds

Learned 2026-12-19 while generalizing the resume capture extension to three platforms.

## What happened

`manifest.json` had two `content_scripts` entries with the same `matches`:

- `["src/platforms.js", "src/main-world.js"]`, `world: "MAIN"`
- `["src/platforms.js", "src/content.js"]` (isolated)

The MAIN world saw `window.ResumeCapture` and the fetch hook ran. The isolated
content script logged `!!window.ResumeCapture === false`, and capture stopped.
Only one `platforms.js` load log appeared, even though the file was listed in both
entries.

Fix: stop sharing the config file across worlds. The isolated content script now
forwards the raw message to the background service worker; the background loads
`platforms.js` with `importScripts` and validates platform, sender page, endpoint,
JSON and payload before storing the capture.

## Check

- Never assume a file listed in both a MAIN-world and an isolated content-script
  entry executes in both worlds. Verify with a world-specific marker.
- Prefer one validation owner (the background service worker) and keep the
  isolated content script a thin, same-origin forwarder.
- For messages from MAIN to isolated, validate `event.source === window` and
  `event.origin === location.origin`; do not pass a page-controlled global.
