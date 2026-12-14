---
name: eqr-task
description: Read and update the host's task board (Winnie's projects) from the shell.
  Use whenever a request names a project, asks what is planned or open, asks to
  add/finish/annotate a task, or when you need to record work, evidence, a
  blocker or a decision against the project it belongs to. The board is the
  single task list on this machine; there is no todo directory any more.
whenToUse: Starting work on a project, checking what is open, creating a task,
  recording progress or evidence, closing a task, or answering "what is next".
---

# eqr-task — the task board

The board is served by Winnie (`winnie-projects`, the console's Projects page,
API `/api/v1/projects`) and is read and written with `eqr-task`
(`~/.local/bin/eqr-task`, source
`~/Projects/Mine/winnie/packages/winnie-projects/src/winnie_projects/cli.py`,
installed by `make eqr-task-install`). The CLI talks to the loopback API with a
machine token, so no browser and no login are involved.

`~/.agents/todo/` was imported into the board on 2026-12-07 and deleted. Do not
recreate it, and do not keep a task list in the conversation or in a scratch
file.

Until 2026-12-08 the board ran on a separate Vikunja deployment; its data was
migrated with `scripts/import-vikunja.py` in the Winnie checkout, and the old
instance is kept read-only for 30 days as the rollback. Nothing should write to
it any more.

## Shape of the board

| Concept | Convention |
| --- | --- |
| Project | one per repository or system; identifier = the old prefix (`H`, `MNY`, `VK`, `STD`, `E`…) |
| Task key | `<identifier>-<number>`, e.g. `H-12`; the number grows per project and is never reused |
| Old ids | imported tasks keep their old id in the title (`H-038 · …`) and that id is recorded as an alias |
| Done | `status: done` plus `completed_at`; `eqr-task list --open` means "not done", so dropped tasks still show |
| Dropped | the `dropped` label, or `status: dropped`; never delete a task to get rid of it |
| Priority | `P0` \| `P1` \| `P2` \| `P3` \| `none` — `none` means unranked, not least urgent |
| Labels | free text, created on first use; `--label` on `list` is AND across repeats |
| Trash | a delete is recoverable for 30 days; do not use it to tidy the board |
| Project info | four Markdown bodies on the project: description, requirements, roadmap, lessons — not a second task list |

## Commands

```sh
eqr-task projects                          # one line per project with open/total
eqr-task list --open                       # everything unfinished, all projects
eqr-task list --project H --label user     # one project, one label
eqr-task list --priority P0 --due-before 2026-12-15
eqr-task search "matrix" --limit 20        # title and description substring
eqr-task show H-038                        # one task, description and comments
eqr-task add --project WN --title "…" --priority P2 --label B-backlog \
             --desc "Done when: …" --note "created from the review"
eqr-task update H-12 --label-add blocked --priority P1
eqr-task update H-12 --due none            # clear the date
eqr-task note H-12 "2026-12-08: …"         # progress comment
eqr-task done H-12 --note "2026-12-08 commit abc123; 642 tests pass"
eqr-task project show WN                   # all four project bodies + task counts
eqr-task project update WN --requirements-file /tmp/wn-requirements.md \
             --roadmap-file /tmp/wn-roadmap.md --lessons-file /tmp/wn-lessons.md
```

Every read command takes `--json`. `add` and `update` accept `--desc-file` to
avoid shell-quoting a long description — prefer it for anything with backticks.

## Project information

The board is the one place where a project's requirements and execution status
live. A task is one piece of work; the project's four Markdown bodies are what a
later agent reads to understand the whole effort and continue it. Keep them in
step with the tasks — a task marked done beside a stale roadmap is not done.

`eqr-task project show <ref>` prints all four. `eqr-task project update <ref>`
writes them; each accepts a literal value or a file, and files are safer for
anything with backticks:

| Body | What belongs there |
| --- | --- |
| `--description` / `--description-file` | What the project is for and what it is not. Also rendered as the project list card. |
| `--requirements` / `--requirements-file` | The requirement checklist. One per line: `- [ ] R1: …` open, `- [x] R1: …` met. Keep the ID so a task comment can quote it. |
| `--roadmap` / `--roadmap-file` | The plan: phases, versions and what has actually shipped. Task progress is computed from the board, not from this text. |
| `--lessons` / `--lessons-file` | Only what this project itself taught (schema, commands, failure modes). A lesson any project would repeat goes to `~/.agents/lessons/`. |

`--status` and `--kind` are accepted by the same command. An empty string
clears a body (`--roadmap ""`); omit the flag to leave it alone. All four are
Markdown and are written in Chinese, like task text, with code, paths and
identifiers verbatim.

Each flag **replaces the whole body**, it does not append: read
`eqr-task project show <ref>` first, edit that text (or its file), then write it
back. Two sessions editing the same document still last-write-wins, so keep the
read and the write in one turn.

Before you finish a turn that changed the plan or finished work: update the
task (comment or `done`), then update `requirements` / `roadmap` on the project
if the change moved them. Do not leave the requirement list in the conversation
or a scratch file.

### If the project does not exist yet

The board is still the home. `eqr-task projects` lists what exists, and
`project show` names the known projects when nothing matches. Create the entry
before recording anything:

```sh
eqr-task project create --name "New system" --identifier NW --kind software \
    --description-file /tmp/desc.md --requirements-file /tmp/req.md \
    --roadmap-file /tmp/roadmap.md --lessons-file /tmp/lessons.md
```

One project per repository or system. A duplicate name or prefix is refused
with the existing project's key; use `eqr-task project update` on that one
instead. Never park the requirements in a `TODO.md`, a README or the chat
"until the project exists" — the board entry is the first step, not a later
cleanup.

## References

| Form | Meaning |
| --- | --- |
| `H-12` | the board key: project identifier + number |
| `H-038` | an older id, resolved through the alias table |
| a UUID | the task's id, e.g. from `--json` |

Two projects may hold the same old id (`ST-005` exists in `staticize` and had a
counterpart in `stdenv`, which was imported as `STD`). The prefix picks the
project; when both exist the one whose identifier matches the prefix wins.

## Language and rich text

- Task titles, descriptions and comments are **written in Chinese**. Code,
  commands, paths, identifiers (`H-038`, `B-backlog`), product names, dates,
  numbers and log strings stay verbatim inside the Chinese sentence.
- Descriptions and comments are Markdown and are stored as Markdown. The console
  renders them through a component that never inserts HTML, so a raw tag is
  shown as text rather than executed — but a bare `<placeholder>` is still
  ambiguous to a reader: put it in backticks, as `<dataDir>` should be.
- There is no format parameter any more. A plain `PATCH` with a Markdown body
  stores exactly what it is given.

## Common failures

| Symptom | Cause | Fix |
| --- | --- | --- |
| `no token: set WINNIE_TASK_TOKEN or create …` | `~/.config/winnie/eqr-task.token` missing | `cd apps/api && .venv/bin/python -m winnie_api.cli.token create --name eqr-task` |
| `cannot reach http://127.0.0.1:8000` | the `winnie-api` user unit is stopped | `systemctl --user start winnie-api.service` |
| `this token is read-only` | the token was minted with `--scope read` | mint a `write` token; a read token is for polling only |
| `identifier X is already in use` | two projects share a key prefix | pick another prefix |
| `the 30-day restore window has closed` | a restore after the trash window | the task is gone; recreate it |
| `project name is ambiguous` | a substring matches several projects | use the identifier |

## Source and checks

- `~/Projects/Mine/winnie/packages/winnie-projects/src/winnie_projects/cli.py` —
  the client; `winnie_api.cli.token` — token mint, list, revoke.
- `make eqr-task-install` installs it; `make eqr-task-check` reports drift
  between this checkout and the installed copy.
- Design, migration checklist and the cutover record: `docs/projects.md` and
  `docs/projects-vikunja-migration.md` in the Winnie repo.
