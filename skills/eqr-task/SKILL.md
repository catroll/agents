---
name: eqr-task
description: Read and update the host's project management (Winnie's board) from
  the shell — projects, groups/versions, tasks, labels, comments, history, trash,
  each project's three Markdown bodies, its lesson files and its memo documents.
  Use whenever a request names a
  project, asks what is planned or open, asks to add/finish/annotate a task, or
  when you need to record work, evidence, a blocker, a decision or project
  memory. The board is the single task list and project record on this machine;
  there is no todo directory and no second project store.
whenToUse: Starting work on a project, checking what is open, creating a project
  or a task, recording progress or evidence, closing a task, writing project
  requirements/roadmap, adding a lesson or a memo, or answering "what is next".
---

# eqr-task — Winnie project management

Winnie's Projects page is the host's single project-management system: the task
board, the project records and the agent memory that must not live in a project
repository. It is served by `winnie-projects` (API `/api/v1/projects`) and
driven from a shell with `eqr-task` (`~/.local/bin/eqr-task`, source
`~/Projects/Mine/winnie/packages/winnie-projects/src/winnie_projects/cli.py`,
installed by `make eqr-task-install`). The CLI talks to the loopback API with a
machine token, so no browser and no login are involved.

`~/.agents/todo/` was imported into the board on 2026-12-07 and deleted. Do not
recreate it, and do not keep a task list, a plan or project memory in the
conversation or a scratch file. Until 2026-12-08 the board ran on a separate
Vikunja deployment; its data was migrated with `scripts/import-vikunja.py` and
the old instance is read-only as the rollback. Nothing should write to it.

The complete design and API reference is `docs/projects.md` in the Winnie repo
(`~/Projects/Mine/winnie/docs/projects.md`); this skill is the operational
version an agent needs.

## 1. The shape of the board

| Concept | Convention |
| --- | --- |
| Project | one per repository or system; identifier = the old prefix (`H`, `MNY`, `VK`, `STD`, `E`…); optionally absent, then keys are `#7` |
| Project kind | `general` or `software`; software only shows a group as a "version" |
| Project status | `active` \| `paused` \| `done` \| `archived`; archived leaves the default list |
| Project info | three Markdown bodies: description, requirements, roadmap |
| Lessons | one file per lesson per project (`YYYYMMDD-<slug>.md`); global lessons stay in `~/.agents/lessons` |
| Memos | a list of documents per project (title + Markdown body), agent working memory outside the repo |
| Group | an ordered bucket of tasks; a version or a phase. Deleting it returns its tasks to the backlog |
| Task key | `<identifier>-<number>`, e.g. `H-12`; the number grows per project and is never reused |
| Old ids | imported tasks keep their old id in the title (`H-038 · …`) and that id is recorded as an alias |
| Task status | `todo` \| `doing` \| `done` \| `dropped`; done records `completed_at`, any other status clears it |
| Done filter | `list --open` means "not done", so `dropped` still shows |
| Dropped | `status: dropped` (the `dropped` label is the old convention); never delete a task to get rid of it |
| Priority | `P0` \| `P1` \| `P2` \| `P3` \| `none` — `none` means unranked, not least urgent |
| Labels | free text, created on first use; `--label` on `list` is AND across repeats |
| Comments | append-only evidence: what was done, when, by whom |
| History | field changes recorded by the API (status, priority, due, group, title, notes, labels, created, deleted, restored), merged with comments into one timeline |
| Trash | a delete is recoverable for 30 days; do not use it to tidy the board |
| Progress | the console's bar excludes `dropped` from both done and total; the project list's "open" counts every task that is not done |

## 2. Commands at a glance

```sh
# projects and their information
eqr-task projects                                  # open/total per project
eqr-task project create --name "New system" --identifier NW --kind software \
    --description-file /tmp/desc.md --requirements-file /tmp/req.md \
    --roadmap-file /tmp/roadmap.md
eqr-task project show WN                    # three bodies + lesson/memo lists + counts
eqr-task project update WN --requirements-file /tmp/req.md \
    --roadmap-file /tmp/roadmap.md

# lessons are files, one per lesson
eqr-task lesson list --project WN
eqr-task lesson add --project WN --slug 20261215-example --title "…" \
    --body-file /tmp/lesson.md
eqr-task lesson show --project WN 20261215-example
eqr-task lesson update --project WN 20261215-example --body-file /tmp/lesson.md
eqr-task lesson delete --project WN 20261215-example --yes

# memos are a document list too
eqr-task memo list --project WN
eqr-task memo add --project WN --title "当前上下文" --body-file /tmp/memo.md
eqr-task memo show --project WN "当前上下文"
eqr-task memo update --project WN "当前上下文" --body-file /tmp/memo.md
eqr-task memo delete --project WN "当前上下文" --yes

# tasks
eqr-task list --open                               # everything unfinished, all projects
eqr-task list --project H --label user             # one project, one label
eqr-task list --priority P0 --due-before 2026-12-15
eqr-task search "matrix" --limit 20                # title and description substring
eqr-task show H-038                                # one task, description, evidence
eqr-task add --project WN --title "…" --priority P2 --label B-backlog \
             --desc "Done when: …" --note "created from the review"
eqr-task update H-12 --label-add blocked --priority P1
eqr-task update H-12 --due none                    # clear the date
eqr-task note H-12 "2026-12-08: …"                 # progress comment
eqr-task done H-12 --note "2026-12-08 commit abc123; 642 tests pass"
```

Every read command takes `--json`. `add` and `update` accept `--desc-file` to
avoid shell-quoting a long description — prefer it for anything with backticks.
Every project body has a `-file` variant for the same reason.

## 3. Project information: three Markdown bodies

The board is the one place where a project's requirements and execution status
live. A task is one piece of work; the three bodies are what a later agent reads
to understand the whole effort and continue it. Keep them in step with the
tasks — a task marked done beside a stale roadmap is not done.

`eqr-task project show <ref>` prints all three. `eqr-task project update <ref>`
writes them; each accepts a literal value or a file:

| Body | What belongs there |
| --- | --- |
| `--description` / `--description-file` | What the project is for and what it is not. Also rendered as the project list card and the project page's first tab. |
| `--requirements` / `--requirements-file` | The requirement checklist. One per line: `- [ ] R1: …` open, `- [x] R1: …` met. Keep the id stable so a task comment can quote it. |
| `--roadmap` / `--roadmap-file` | The plan: phases, versions and what has actually shipped. Task progress is computed from the board, not from this text. |

`--status` and `--kind` are accepted by the update command. An empty string
clears a body (`--roadmap ""`); omit the flag to leave it alone. All three are
Markdown and are written in Chinese, like task text, with code, paths and
identifiers verbatim.

Each flag **replaces the whole body**, it does not append: read
`eqr-task project show <ref>` first, edit that text (or its file), then write it
back. Two sessions editing the same document still last-write-wins, so keep the
read and the write in one turn.

### Lessons: one file per lesson

Project lessons are files, not a body, mirroring `~/.agents/lessons`: one
lesson per file, a stable stem (`YYYYMMDD-<slug>`), a title and the full
Markdown body. A lesson about one project lives here; a lesson any project
would repeat stays in `~/.agents/lessons/` with its `INDEX.md` line.

```sh
eqr-task lesson list --project WN
eqr-task lesson add --project WN --slug 20261215-example --title "…" \
    --body-file /tmp/lesson.md
eqr-task lesson show --project WN 20261215-example
eqr-task lesson update --project WN 20261215-example --body-file /tmp/lesson.md
eqr-task lesson delete --project WN 20261215-example --yes
```

`project show` lists lesson files (`<slug>.md` + title) but not their bodies, so
a handoff opens only what looks relevant. A lesson reference is a UUID, a
unique id prefix (four characters or more), the exact slug with or without
`.md`, a unique slug prefix, or a title/substring.

- The file stem is chosen at creation and fixed afterwards; delete and recreate
  to rename one. Keep it in the `YYYYMMDD-<slug>` form.
- A lesson update replaces the whole body; `--title` alone leaves the body
  alone.
- Deleting requires `--yes`; lessons have no trash. Prefer updating a wrong
  lesson over deleting it.

### Memos: a document list, not a fifth body

A project has a list of memo documents, each with a title, a Markdown body and
its own timestamps. They are the agent's own memory: use one when a fact
matters to this project but does not belong in its repository — a host-local
path, an external URL, a half-formed question, the commands that reproduced an
investigation, a decision still in progress.

```sh
eqr-task memo list --project WN
eqr-task memo add --project WN --title "当前上下文" --body-file /tmp/memo.md
eqr-task memo show --project WN "当前上下文"
eqr-task memo update --project WN "当前上下文" --title "当前上下文（更新）"
eqr-task memo update --project WN "当前上下文（更新）" --body-file /tmp/memo.md
eqr-task memo delete --project WN "当前上下文（更新）" --yes
```

`project show` lists memo titles, ids and timestamps but not their bodies, so a
handoff reads the list and opens only what looks relevant. A memo reference is
a UUID, a unique id prefix (four characters or more), an exact title or a
unique title substring.

- One memo per topic. A requirement belongs in `requirements`, a plan in
  `roadmap`, a durable project lesson in a lesson file; do not duplicate them
  in a memo.
- A memo update replaces the whole body; `--title` alone leaves the body alone.
- Deleting requires `--yes`; memos have no trash. Prefer updating a memo over
  deleting it, and delete only content that is wrong or obsolete.
- No secrets. The vault is the only home for a secret; a memo may point at a
  vault entry, never contain its value.
- The owner can read and edit every memo; it is not a hidden scratchpad. Keep
  it useful to the next agent.

### If the project does not exist yet

The board is still the home. `eqr-task projects` lists what exists, and
`project show` names the known projects when nothing matches. Create the entry
before recording anything:

```sh
eqr-task project create --name "New system" --identifier NW --kind software \
    --description-file /tmp/desc.md --requirements-file /tmp/req.md \
    --roadmap-file /tmp/roadmap.md
```

One project per repository or system. A duplicate name or prefix is refused
with the existing project's key; use `eqr-task project update` on that one
instead. Never park the requirements in a `TODO.md`, a README or the chat
"until the project exists" — the board entry is the first step, not a later
cleanup.

## 4. Groups, versions and tasks

A group is an ordered bucket. A software project calls it a version, a general
project a phase or theme. A task with no group is in the backlog; the sequence
is `todo` → `doing` → `done` (or `dropped`). Moving a task between groups is
done on its own page in the console or with `--group` in a PATCH; the CLI's
`update` does not expose grouping, so use the console for that.

The rules that surprise people:

- Deleting a group returns its tasks to the backlog, in their previous order.
- Shipping a group records `shipped_at` and leaves every task as it was; open
  tasks stay open so the owner sees what missed the version.
- Reordering must name every id in that bucket once; a partial list is a 400.
- A task cannot move to a group in another project.
- A delete is a 30-day trash, not a purge; restore puts it back in its bucket.

Some board operations exist in the console/API but not in the CLI: creating or
renaming a group, grouping a task, deleting/restoring a task, and renaming or
deleting a label. The command table in §2 is the complete CLI surface; the HTTP
table in `docs/projects.md` is the complete API surface.

## 5. Finding things

A **project reference** is matched by identifier first, then exact name, then a
unique substring. An ambiguous substring is refused with the candidates; use the
identifier. The same reference works for `project show/update`, `list --project`
`add --project` and every `memo` command's `--project`.

A **task reference** is a key (`H-27`), an older id (`H-038`, resolved through
the alias table) or a UUID. Two projects may hold the same old id (`ST-005`
existed in two), so the prefix picks the project; when both exist the one whose
identifier matches the prefix wins.

The aggregate list filters on the server:

| Flag | Effect |
| --- | --- |
| `--project X` | one project (by identifier/name/substring) |
| `--open` / `--done` | not-done / done; default is all |
| `--label L` | repeatable, AND across repeats |
| `--priority P0..P3` | one rank; `none` is unranked |
| `--due-before D` | `YYYY-MM-DD` |
| `--search Q` | title and description substring |
| `--limit N` | cap the rows; the response carries the server total |

## 6. The workflow an agent follows

1. **Read first.** `eqr-task list --open --project X` and
   `eqr-task project show X`. If the project is missing, create it.
2. **Record before and during.** A durable decision taken in the chat goes onto
   the board before the reply: the task description, a comment, or the project's
   requirements/roadmap if it moved them.
3. **Update in the same turn work starts, finishes, blocks or changes scope.**
   - progress: `eqr-task note KEY "2026-12-15: …"`;
   - completion: `eqr-task done KEY --note "date, command/file, observed result"`;
   - scope/blocker: `eqr-task update KEY --priority … --label-add blocked` plus a
     comment naming the concrete blocker.
4. **Keep the project record honest.** When the change moved a requirement or a
   phase, update `requirements` / `roadmap` in the same turn. Put project-only
   knowledge in a lesson file (`eqr-task lesson add`), and working context that
   cannot live in the repo in a memo (`eqr-task memo add`).
5. **Hand off.** A new agent needs `project show X` (three bodies + lesson and
   memo lists) and `list --open --project X`; open a lesson or memo with its
   `show` command when the title looks relevant. Do not leave the plan only in
   the conversation.

Work open `P0` first, then `P1`, then the earliest due date. The batch label
(`B<YYYYMMDD>-<slug>`, or `B-backlog`) only orders work inside one project.
Dropped work gets `status: dropped` and a reason, not a delete. Keys are never
reused, and a task that spanned two projects lives in the one that has to
change.

## 7. Language and Markdown

- Task titles, descriptions, comments and the five project bodies are **written
  in Chinese**. Code, commands, paths, identifiers (`H-038`, `B-backlog`),
  product names, dates, numbers and log strings stay verbatim inside the
  Chinese sentence.
- Descriptions, comments and project bodies are Markdown and stored as Markdown.
  The console renders them through a component that never inserts HTML, so a raw
  tag is shown as text rather than executed — but a bare `<placeholder>` is
  still ambiguous to a reader: put it in backticks, as `<dataDir>` should be.
- There is no format parameter. A plain `PATCH` with a Markdown body stores
  exactly what it is given.

## 8. References and failures

| Symptom | Cause | Fix |
| --- | --- | --- |
| `no token: set WINNIE_TASK_TOKEN or create …` | `~/.config/winnie/eqr-task.token` missing | `cd apps/api && .venv/bin/python -m winnie_api.cli.token create --name eqr-task` |
| `cannot reach http://127.0.0.1:8000` | the `winnie-api` user unit is stopped | `systemctl --user start winnie-api.service` |
| `this token is read-only` | the token was minted with `--scope read` | mint a `write` token; a read token is for polling only |
| `identifier X is already in use` | two projects share a key prefix | pick another prefix |
| `project <name> already exists` / `identifier X already belongs to …` | the project is already on the board | use `eqr-task project update` on the named project |
| `the 30-day restore window has closed` | a restore after the trash window | the task is gone; recreate it |
| `project name is ambiguous` | a substring matches several projects | use the identifier |
| `no project matches …` | the project was never created | `eqr-task project create --name … --identifier …` |
| `no memo matches …` | the memo was never added, or the ref is wrong | `eqr-task memo list --project X` |
| `memo title is ambiguous` | several titles contain the substring | use the memo id or a four-character id prefix |
| `pass --yes to delete a memo` | memos have no trash and delete is permanent | pass `--yes` only after confirming the content is obsolete |
| `no lesson matches …` | the lesson was never added, or the ref is wrong | `eqr-task lesson list --project X` |
| `a lesson with slug … already exists` | the file stem is taken in that project | pick another stem; slugs are not reused |
| `pass --yes to delete a lesson` | lessons have no trash and delete is permanent | pass `--yes` only after confirming the lesson is obsolete |

- The client: `packages/winnie-projects/src/winnie_projects/cli.py`;
  `winnie_api.cli.token` mints/lists/revokes tokens.
- `make eqr-task-install` installs it; `make eqr-task-check` reports drift.
- Complete design, API table, console behaviour and migration history:
  `~/Projects/Mine/winnie/docs/projects.md`.
