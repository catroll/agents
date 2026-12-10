# A pasted bearer token expires from its own `exp`, not from when it was written

**Error string / trigger:** `HTTP 401: {"code":"TOKEN_EXPIRED","message":"Token has expired"}`
from a scheduled job whose credential file is updated by hand, while the file's mtime looks
too recent for the token to have expired.

## What happened

`info-panel-collect.service` failed at 2026-12-08 00:13 and 2026-12-09 00:11 with
`TOKEN_EXPIRED` for the relay provider. The token file had been rewritten on 2026-12-08
01:16, so the first reading was "24-hour token, pasted at 01:16, so the 12-09 00:11 run
should still be valid". Wrong: the owner pastes the bearer from browser devtools, and that
bearer was minted when the site issued it, not when it was pasted. The 12-08 01:16 paste
carried a token that expired before 12-09 00:11.

Decoding the JWT payload (base64url, no signature check, no secret printed) gave the real
picture: `iat 2026-12-09T09:33:58+08:00`, `exp 1796866438` = `2026-12-10T09:33:58+08:00`,
`exp - iat = 24h` exactly. The predictable failure is the first scheduled run after that
instant — 2026-12-11 00:10 — not 24 hours after the file changed.

## Check next time

1. Never infer a credential's lifetime from a file mtime, a "last updated" log line, or the
   time it was pasted. Read the claim that governs it:
   ```sh
   python3 - <<'EOF'
   import base64, json, os
   t = [l.split("=",1)[1].strip() for l in open(os.path.expanduser("~/.config/<svc>/<creds>.env")) if l.startswith("TOKEN=")][0]
   p = t.split(".")[1]; p += "=" * (-len(p) % 4)
   d = json.loads(base64.urlsafe_b64decode(p))
   print(d.get("iat"), d.get("exp"), (d.get("exp") or 0) - (d.get("iat") or 0))
   EOF
   ```
   Print only claims and the epoch difference — never the token, never the signature.
2. Compare `exp` with the timer's next fire time (`systemctl --user list-timers`), not with
   "now", to decide whether the next run will fail.
3. Separate "the unit failed" from "data was lost": the relay only returns the last 5 days,
   so a daily collector that fails twice loses nothing yet. Say which one it is.
4. Before proposing a fix, check whether the keepalive/heartbeat path actually refreshes the
   credential. Sending `GET /subscriptions/active` every 10 minutes keeps the account's
   `last_active_at` fresh but returns no new bearer and no `Set-Cookie`, so it does not
   extend the JWT.

## Negative results worth keeping

- The relay's keepalive responses (`{"code":0,"message":"success","data":[]}`) carry no
  token, no `Set-Cookie`; the panel never writes a credential from a response. A recurring
  401 therefore needs either a refresh endpoint, a long-lived API key, or an alert before
  expiry — a manual re-paste cannot be scheduled.
- A token saved at 2026-12-06 15:26 with `length=1` (an empty save) shows the settings form
  can overwrite the file with a blank token; when a token "expires early", check the stored
  length too.
