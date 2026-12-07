---
name: eqr-task
description: Read and update the host's task board (local Vikunja) from the shell.
  Use whenever a request names a project, asks what is planned or open, asks to
  add/finish/annotate a task, or when you need to record work, evidence, a
  blocker or a decision against the project it belongs to. The board is the
  single task list on this machine; there is no todo directory any more.
whenToUse: Starting work on a project, checking what is open, creating a task,
  recording progress or evidence, closing a task, or answering "what is next".
---

# eqr-task — the task board

Tasks live on the local Vikunja instance (<https://todo.eqr.hosts.d3v.cn/>)
and are read/written with `eqr-task` (`~/.local/bin/eqr-task`, source
`~/Projects/Mine/WLB/tools/eqr-task/`). The CLI talks to the loopback API with a
scoped token, so no browser and no login are involved.

`~/.agents/todo/` was imported into the board on 2026-12-07 and deleted. Do not
recreate it, and do not keep a task list in the conversation or in a scratch
file.

## Shape of the board

| Concept | Convention |
| --- | --- |
| Project | one per repository or system; identifier = the old prefix (`H`, `MNY`, `VK`, `STD`, `E`…) |
| Task key | `<identifier>-<index>`, e.g. `H-12`; imported tasks also carry their old id in the title (`H-038 · …`) |
| Done | the `done` flag; the web list hides finished tasks by default |
| Priority | field: `P0`→5, `P1`→4, `P2`→3, `P3`→2 |
| Batch | label `B<YYYYMMDD>-<slug>` or `B-backlog`; orders work **inside one project** |
| Owner | label `user` = only the owner can do it |
| Blocked / dropped | labels `blocked` / `dropped`, with the reason in a comment |

## Reading

```bash
eqr-task projects                       # identifier, title, open/total
eqr-task list --open                    # everything open, P0 first then due date
eqr-task list --project H --open
eqr-task list --project VK --label B20261207-vikunja
eqr-task list --priority P0 --due-before 2026-12-31
eqr-task search tinyauth                # title + description
eqr-task show H-038                     # description, labels, comments
eqr-task show VK-6 --json               # machine-readable
```

Start a turn that names a project by reading that project's open list
(`eqr-task list --project <ID> --open`); the reply should name the task key it is
working on.

## Writing

```bash
eqr-task add --project H --title "…" --priority P2 --label B20261207-nav \
    --desc "Done when: …"
eqr-task note H-12 "progress: schema migrated, UI next"
eqr-task update H-12 --priority P1 --label-add blocked --note "why: waiting on root"
eqr-task update H-12 --due 2026-12-20
eqr-task done H-12 --note "2026-12-07 commit abc123; curl /api/v2/info 200; 16 tests pass"
```

Rules that keep the board trustworthy:

- A new task carries **Done when** in its description and a priority; without
  them it is not ready to start.
- Evidence (date, command or file, observed result) goes on the task via
  `done --note` or `note`, in the same turn the work happens. A reply is not the
  record.
- A blocker is a comment naming the concrete condition, plus the `blocked`
  label — not just a status change.
- Do not delete tasks. Dropped work keeps its key: `--label-add dropped` and a
  comment with the reason. Keys are never reused.
- A task that spans two projects lives in the project that has to change; the
  other one gets a comment pointing at it.

## Language and rich text

- Task titles, descriptions and comments are **written in Chinese**. Code,
  commands, paths, identifiers (`H-038`, `B-backlog`), product names, dates,
  numbers and log strings stay verbatim inside the Chinese sentence.
- Descriptions are markdown. The CLI sends/reads them with `?format=markdown`
  (Vikunja stores rich text as HTML, so this is what makes the board render
  bold, lists and inline code). If you call the API yourself:
  - keep `?format=markdown` on `GET`, on `POST`, and on `PUT`;
  - a plain `PATCH` silently ignores the parameter and stores markdown as
    literal text — edit descriptions through `eqr-task update --desc` (it uses
    PUT) or by hand with PUT;
  - wrap angle-bracket placeholders such as `<dataDir>` in backticks: the
    renderer drops raw HTML, and an unescaped token makes the paragraph
    disappear from the board.

## References

`eqr-task` accepts three forms, and only the first is a real id:

| Form | Meaning |
| --- | --- |
| `#563` / `563` | numeric task id (always works, including `Inbox` tasks) |
| `H-12` | board key = project identifier + task index |
| `H-038` | imported old id, matched against the title prefix, then the index |

`ST-005` is ambiguous: `staticize` and `stdenv` both used the `ST` prefix
historically, so StdEnv was imported as `STD` and its old ids stayed in the
titles. Use the board key (`STD-5`) when a project has an identifier, or the
numeric id from `--json`.

## Common failures

| Symptom | Cause | Fix |
| --- | --- | --- |
| `eqr-task: no API token …` | `~/.config/vikunja/eqr-task.token` missing | `scripts/bootstrap-token.py` (needs the Vikunja SQLite) |
| `cannot reach http://127.0.0.1:8798` | the `vikunja.service` user unit is stopped | `systemctl --user start vikunja.service` |
| `401 … invalid token` from a specific endpoint | token permission group is wrong (groups are v2 path segments: `tasks_labels`, `tasks_comments`) | grants live in `scripts/bootstrap-token.py` |
| task shows `due 0001-01-01` | Vikunja's zero time means "no date" | the CLI hides it; a raw API read needs the same check |

## Not veans

Vikunja ships an official agent CLI, `veans`. It is **not installed here** and
should not be: its bot-user endpoints are unreachable for API tokens (routes
under `/api/v2/user/…` are excluded from token authorization), so `veans init`
needs an interactive browser OAuth on this OIDC-only account; it binds one repo
to one project through `.veans.yml`, so the 18-project board would need 18
configs; and its workflow forbids an agent to close its own task, which is the
opposite of the evidence-on-completion rule this machine uses. `eqr-task` covers
the same ground with the board as it exists.

## Source and checks

- `~/Projects/Mine/WLB/tools/eqr-task/` — CLI, `scripts/bootstrap-token.py`,
  `scripts/import-todo.py`, 16 unit tests.
- `make test`, `make check`, `make format-check` in that directory.
- Design and the migration record: `work/2026/Q4/12/20261207-task-board-migration.md`
  in the WLB repo.
