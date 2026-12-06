# tinyauth forwards only username/name/email; groups and real email need a source

Trigger: an app behind tinyauth reads `Remote-Groups` (or `Remote-Email`) and gets
an empty/placeholder value, or a design assumes tinyauth is a user directory.

## What v5.2.0 actually carries

`internal/model/context.go` `BaseContext` is `{Username, Name, Email}` — that is
the whole identity for every provider. `proxy_controller.go` emits:

| header | when |
| --- | --- |
| `Remote-User` | always |
| `Remote-Name` | always |
| `Remote-Email` | always |
| `Remote-Groups` | **only** `IsLDAP()` or `IsOAuth()` |
| `Remote-Sub` | **only** `IsOAuth()` |

Local users (`users.txt`) have no groups at all, so `Remote-Groups` is simply
absent — a `request_header -Remote-Groups` in Caddy then leaves the app with no
value, not a 403.

## Local-user name/email are synthesized, not stored

`users.txt` is `username:bcrypt[:totp]`; no email column. `user_controller.go`
fills the gaps:

- name → `auth.userAttributes.<user>.name`, else `utils.Capitalize(username)`
- email → `auth.userAttributes.<user>.email`, else `<username>@<cookie domain>`
  (`utils.CompileUserEmail`), e.g. `catroll@eqr.hosts.d3v.cn`

So "the header is present" does not mean "a real address is there". Check the
value, and configure `--auth.userattributes.<user>.email` (YAML
`auth.userAttributes`) before an app mails or displays it.

The other 14 OIDC attributes (`given_name`, `picture`, `phone_number`,
`address`, …) only reach OIDC clients, never a forward-auth upstream.

## Check next time

```sh
tinyauth --help | grep -E 'userattributes|Remote'   # field list of the installed build
```

then assert on the actual header: `curl -sI -H 'Remote-User: x' <upstream>` is
not a test of tinyauth; ask tinyauth itself (`GET /api/context/user` with a live
session cookie — the cookie name is `tinyauth-session-<hash>`, see
`20261120-tinyauth-local-appurl.md`).

Related: per-project detail in `~/Projects/Mine/WLB/tools/homepage/docs/auth.md`
§2.1.
