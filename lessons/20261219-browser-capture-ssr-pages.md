# A resume page may render data server-side, so fetch/XHR hooks see nothing

Learned 2026-12-19 while verifying Lagou and Maimai browser capture.

## What happened

- Lagou `/wn/resume/myresume` no longer called the old `resume/mine` endpoint;
  the full resume was in Next.js SSR
  `window.__NEXT_DATA__.props.pageProps.resumesDetaill`.
- Maimai `/profile/resume_detail` also rendered resume data server-side; its
  fetch/XHR resource list contained no resume API call. Hooking page fetch/XHR
  never captured it.

## Check

1. Before writing a hook, check the page's data source:
   - `window.__NEXT_DATA__` / `__INITIAL_STATE__` / inline JSON;
   - `performance.getEntriesByType('resource')` for the actual API calls;
   - whether the rendered HTML already contains the resume sections.
2. If SSR provides the data, read the SSR payload directly in the MAIN-world
   script and wrap it in the adapter's expected envelope.
3. If the page is server-rendered but has a separate JSON endpoint, the isolated
   content script can perform one read-only GET with `credentials: "include"` and
   send the response through the same validation path. Keep it once per page
   load, no retries, no background polling.
4. Verify against real data and the CLI adapter, not only a fetch fixture.
