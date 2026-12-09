# A link sweep over a directory another session is also writing reports their broken links as yours

## Trigger

`grep -oh 'https\?://...' docs/<newdir>/*.md | curl` lists 404s and `github.com/<owner>/<repo>` placeholders that never appear in your own files — because a second agent session created files in the same directory while you were working.

## What happened (2026-12-09)

`docs/ec/` did not exist; I created `README.md` + `01`–`04` and then swept "all `*.md` in the directory" for broken links. The sweep returned 109 links, including `datatracker.ietf.org`, `github.com/<owner>/<repo>/releases.atom` and Postgres docs — none of them mine. A parallel session had written `10-build-vs-buy.md`, `11-architecture.md`, `12-payments-cn.md`, `15-roadmap.md` into the same fresh directory in the same minutes, and its files referenced two chapters (`13`, `14`) that did not exist yet. Had I trusted the result, I would have reported 13 broken citations that were not in my change, and the README I was about to commit listed links to files that were still being written.

## The check that catches it next time

1. **Keep the list of files you created.** Sweep only that list (`grep ... README.md 01-*.md 02-*.md ...`), never `*.md` in a directory you did not fully own.
2. **`ls -lt` and `git status --short` before interpreting results.** A file with another session's mtime, or an untracked file you did not create, means the directory is shared: exclude it and do not "fix" it.
3. **A shared index lists only what you own.** In the README, name the other series as a series (code spans, no per-file links) until it is committed; a link to an untracked, still-changing file is a broken link the moment you push the index.
4. **Commit explicit paths**, never `git add docs/<newdir>/` — that would have committed another session's half-finished chapters.

Negative result worth keeping: the second session's files were complete and correct; the only defect was mine to avoid — scoping, not the other work.
