# Login succeeds, then the session is gone: tinyauth's post-login fallback is `/logout`

**Signal**: a user clicks "sign out" in an app, logs in again on the portal, and
is thrown back to the login page. `journalctl -u tinyauth` shows
`Login successful` (username) followed ~0.5 s later by `POST /api/user/logout`
with `Referer: https://auth.<domain>/logout` — never a `/continue`. The exercise
repeats for as long as the user keeps logging in.

**Cause**: tinyauth (v5.2.0 SPA) sends the browser to `/logout` in two places
that look unrelated to signing out:

1. the root route `/`, whenever the visitor is authenticated;
2. the post-login redirect, whenever the login URL carries no `redirect_uri`
   (`login_for` is not `app` and there is no return target).

The gateway's own `/logout` page posts the sign-out, so "login without a return
target" and "visit the portal root while signed in" both destroy the session
that was just created. Our apps point their "sign in" links at the portal root
(`https://auth.<domain>/`), and the logout page redirected to bare `/login`, so
both paths hit it.

**Fix**: never hand the IdP's SPA a parameterless entry URL. At the Caddy site
in front of it: `@bare_login` (`path /login` + `not query redirect_uri=*`) and
the root `/` both 302 to `/login?login_for=app&redirect_uri=<nav page>`, and the
sign-out page returns to the public nav page instead of `/login`.

**Check**: reproduce with a throwaway IdP instance and a headless browser before
and after the change —
`/login` (no params) + successful login → final URL `/logout` is the failure;
`/login?login_for=app&redirect_uri=…` → `/continue` → target is correct. Then
assert, during a login and while visiting the root, that **no**
`POST /api/user/logout` is issued.

Gotcha found while writing the rule: `redir /login?login_for=…&redirect_uri=… 302`
is parsed as a path+query *matcher* followed by the status, so `Location` becomes
the literal `302`; `caddy validate` accepts it. Write the absolute URL
(`redir https://auth.<domain>/login?… 302`) and assert the rendered Location.

Related: `20261119-app-logout-behind-forward-auth.md` (whose cookie actually ends
the session) and `tools/homepage/docs/auth.md` §6.8.
