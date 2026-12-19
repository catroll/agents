# A standard RRULE key outside the parser's subset drops the whole event

**Signal**: `unsupported rrule key WKST` from an expander, and a recurring
record that the API/list returns yet appears in no calendar view. Related shape:
a caller that `continue`s past a per-record parse error while the row count
still looks correct.

**What happened (2026-12-15, GitPIM)**: Android `CalendarContract` writes `WKST`
on almost every recurrence rule. GitPIM's `ParseRRule` treated any key outside
its documented subset as fatal, `ExpandEvent` returned an error, and
`occurrences()` swallowed it with `continue`. `GET /api/v1/events` still
returned all 20 recurring events, so a row-count check passed, while the day,
week, month and year views showed none of them — the owner reported "GitPIM
shows only part of the schedule".

**The generalisable rule**: a parse failure must not silently delete a record.
Handle the field, ignore it with a warning, or fail the request — never
`continue` past it. For an RRULE specifically, `WKST`, `BYHOUR`, `BYSECOND` and
similar standard keys are noise to a date-level expander; accept them. A subset
parser that errors on the *whole* rule turns an unknown key into a missing
calendar event.

**The check that catches it next time**: do not compare stored rows with
rendered rows by count. Assert that one *known recurring* record appears in each
view (day/week/month/year) for a year after its start; a uniform drop is
invisible to a count check.

**Negative results worth keeping**: nothing was lost from the store. The 20
events were in the Markdown, in git history and in `GET /api/v1/events`; only
expansion was broken. That is exactly why a data-integrity check missed it.

**Fix that landed**: `Rule.WeekStart` (default Monday) parsed from `WKST`, weekly
intervals counted and placed from the WKST boundary, plus two regression tests in
`internal/domain/calendar/expand_test.go`; `docs/tech-spec.md` §6.1 now lists
`WKST`. Project lesson: GitPIM board, task GP-10.
