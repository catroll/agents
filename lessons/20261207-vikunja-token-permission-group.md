# Vikunja API token says "invalid token" when a permission group is misspelled

2026-12-07, bootstrapping the token for `eqr-task` on the local Vikunja 2.8.0.

## Signal

```
GET /api/v2/tasks/2  ->  401 {"code":11,"message":"missing, malformed, expired or otherwise invalid token provided"}
```

The same token returned 200 for `/api/v2/projects` and `/api/v2/info`, and adding
`tasks: ["read_one"]` fixed it. A wrong permission name looks like a *bad
credential*, not a missing permission — there is no 403 to guide you.

## Cause

Vikunja API tokens carry `{group: [permission]}` and the check compares the
request's echo route against a table built from the v2 path segments:

- `/api/v2/tasks/:task`                    → group `tasks`
- `/api/v2/tasks/:task/labels`             → group `tasks_labels`
- `/api/v2/tasks/:task/comments`           → group `tasks_comments`
- `/api/v2/projects/:project/tasks`        → group `tasks` (special-cased)

Group names are the path with `:` segments dropped and the rest joined by `_`
(`pkg/models/api_routes.go`, `getRouteGroupName`). "comments" and "labels" are
not the group names, and `read_all` does not cover single-resource GET — that is
`read_one`.

## Check next time

- Before writing a token: read `pkg/models/api_routes.go` (or use the web UI's
  token dialog) instead of guessing group names.
- After writing one: probe one endpoint per group and print the status; a 401
  from an endpoint the token should reach means a wrong group/permission pair,
  not a bad token row. The owner id and `token_sha256` are the two things that
  make a token invalid for real.
- `eqr-task` keeps its working set in `scripts/bootstrap-token.py`; keep it
  there rather than hand-editing `api_tokens` again.
