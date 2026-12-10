# A rotated, single-use refresh token has exactly one owner: a second instance sharing it revokes the session

Trigger: `刷新 token：HTTP 401：invalid refresh token` / `REFRESH_TOKEN_INVALID`
right after a refresh worked, or a browser session that logs itself out when a
daemon refreshes, or a scratch test instance started against the same
credentials file.

## What happened

The relay's `refresh_token` rotates on every use and the server treats a later
reuse of an already-rotated token as theft: it revokes the whole login session.
I documented that ("不能与浏览器共用") and then, while verifying the panel's
auto-refresh, started a scratch instance on another port that read the **same**
`~/.config/info-panel/info-panel.env`. The scratch instance refreshed first,
rotating the token; the production instance's next refresh reused the old one
and the relay answered `REFRESH_TOKEN_INVALID`. Every subsequent attempt with
the rotated-away value failed the same way, so the session is gone until a
browser login (which is behind Cloudflare Turnstile) issues a new one.

## The rule

- Exactly one process may hold and rotate a refresh token. Before starting any
  second instance, ask: does it read a credentials file containing a refresh
  token? If yes, do not start it.
- Test the refresh *logic* against a fake server (the unit tests do), and make
  the real end-to-end call from the single production instance — accepting that
  the session in hand will be consumed.
- If a second consumer must exist (browser + daemon), give each its own login
  session, never one token file.
- Recovery needs a human: the login form is captcha-gated, so a dead session is
  not repairable from code.

## Evidence

`/tmp/ka-dbg/env` (a copy of the production file) and the production service
both refreshed the same `rt_…`; the production log then showed
`keepalive token refresh failed: 刷新 token：HTTP 401：invalid refresh token`, and
the credential file kept an access token that the relay rejected as
`INVALID_TOKEN` until a new login.
