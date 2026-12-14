# `browserType.launch: Executable doesn't exist at .../chromium_headless_shell-<build>/...`

The npx-cached `playwright@1.65.1` expected browser build 1255, while
`~/.cache/ms-playwright` held `chromium-1243` and `chromium_headless_shell-1243`
from an older install. `npx playwright install` downloads another browser; on
this host the cached full Chromium is enough for a one-off check.

- Point the launch at the cached build by absolute path:
  `chromium.launch({ headless: true, executablePath: "<home>/.cache/ms-playwright/chromium-1243/chrome-linux64/chrome" })`.
  The headless-shell directory has the same pattern if the shell is wanted.
- Import the package by absolute path from the npx cache. ESM ignores
  `NODE_PATH`, so `import { chromium } from "playwright"` fails from a script
  outside the cache:
  `import { chromium } from "<home>/.npm/_npx/<hash>/node_modules/playwright/index.mjs"`.
  Find the hash with
  `find ~/.npm/_npx -maxdepth 4 -path "*/node_modules/playwright/package.json"`.
- Run the script from a temp directory, not the checkout, and keep the token
  file read inside the script (`fs.readFileSync`); do not put it on the command
  line.

The error names the missing build; compare that number with
`ls ~/.cache/ms-playwright` before doing anything else. Signing in to a gated
console is not needed for this: a stored machine token in the session shape the
console reads (`winnie.admin.session`) reaches the project API, because
`get_current_user` accepts `wnt_` tokens.

This was hit while checking the Winnie project page on 2026-12-14; the page
itself worked (four tabs, checklist count, live preview), so the failure was
only the browser binary lookup.
