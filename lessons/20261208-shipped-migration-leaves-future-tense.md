# After a cutover the words that described it as "planned" survive

## Signal

The migration was committed, verified and reported complete, and two documents
still said the opposite:

```
docs/projects.md:  "This package is also the intended home ... That is a planned
                    replacement, not a shipped one ... the board of record stays
                    Vikunja"
~/.agents/AGENTS.md: "Write the remaining steps onto the Vikunja board"
```

Both were written before the cutover and were correct then. Nothing in the
change set touched them, so no test, build or diff flagged them.

## Why it is easy to miss

A cutover updates the design doc, the decision record and the plan — the places
that describe *the change*. The status line at the top of an older document and
a passing mention inside an unrelated section are edited by nobody.

`grep` finds them; reading the files you remember changing does not.

## The check

Before saying a migration is done, search for the **old name** everywhere a
reader could act on it:

```bash
grep -rn "<old-service>" docs/ README.md ~/.agents/AGENTS.md ~/.agents/skills/
```

Read every hit and classify it: history (keep — it explains why), rollback
(keep — accurate), or "still planned" (fix). A sentence that names the old
service as the place to *write work* is always the third kind.

## Cost when it is skipped

The next session follows the document, writes to a service that no longer
receives writes, and the work disappears. It reads as a tool bug, not a stale
note.
