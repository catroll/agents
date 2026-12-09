# GitHub REST search dies after ~10 unauthenticated calls — query the authenticated token first

## Signal

Mid-way through a repo survey:

```
API rate limit exceeded for 111.60.80.86. (But here's the good news: Authenticated requests get a higher rate limit...)
```

`/rate_limit` before the run showed `core: 56/60` and `search: 10/10` — both nearly full, so the run
looked affordable. It was not: every `curl https://api.github.com/...` here is **unauthenticated**, and
the search quota is only 10 requests per minute, core 60 per hour.

## Cause

- Anonymous `search` = 10/min, `core` = 60/h per IP. My loop of `releases/latest` per repo and
  `commits?since=…` per repo ate the hourly core budget (each repo = 1 request, ~15 candidates = ~15,
  plus a second pass), and a batch search burned the 10/min search window.
- `gh` is not installed on this host, so there is no CLI token. The token that does exist is in
  `~/Projects/StdEnv/scripts/private.json` (`github.access_token.{suggest|…}`), the same one
  `githubtoy.py` loads — and `githubtoy.py` itself worked fine at 100 req/h+ because it authenticates.

## Check that catches it next time

- Before a multi-repo survey, test **which** credentials you have:
  `curl -s -u "$(python3 -c '…private.json…')" https://api.github.com/rate_limit` — authenticated shows
  `limit: 5000`, anonymous shows `60`. If it shows 60, batch the metadata in **one** search with
  `repo:owner/name` qualifiers (up to ~10–15 per search) instead of one request per repo.
- Treat `/rate_limit` as "quota left this minute", not "quota for my run": `search: 10/10` still means
  10 requests total in that window, and `releases/latest` 404s cost the same as hits.
- Cheap, quota-free alternatives for the same facts: `https://raw.githubusercontent.com/<repo>/HEAD/<file>`
  (README, LICENSE, composer.json) and `https://api.github.com/repos/<owner>/<repo>` only when the
  search payload lacks the field.

## What I did

Split the survey into one batched `search/repositories?q=repo:a+repo:b+…` call for stars/language/
license/pushed_at, raw README/LICENSE fetches for positioning and license text, and a single
`commits?since=` pass per repo only for the shortlist. The answer was completed without authenticated
access; the lesson is to check `limit` (not `remaining`) and prefer batching, not to "retry later".

Result: the report used 3 search calls + ~25 raw fetches + ~8 core calls, inside the anonymous budget.
