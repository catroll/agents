# A review finding is a claim: open the cited line before you implement it

Learned 2026-12-16 while acting on a review of the Winnie phone console.

## What happened

A delegated review produced five "P0" findings. Two did not survive a look at
the cited code:

- "The Limit dropdown is not passed on five tabs; `shared` has no `limit`" —
  `apps/admin/src/pages/PhonePage.tsx:251` reads
  `const shared = { deviceId: device, since: windowSince, limit };`. Every tab
  passed it. Only the command tab had a real defect (its route caps `limit` at
  100 while the selector offered 500).
- "The hidden-sender chip must remove the address when pressed" — it already
  did, and the pressed state is a plain toggle that matches the removable
  badges beside it. Only the wording misled.

Implementing either as written would have "fixed" working code; the second would
have changed a deliberate interaction.

## The check

Before implementing a review finding, yours or a delegated one:

1. Open the exact `file:line` it cites and read that line in the current file.
   A summary is a claim about code, not the code.
2. For a **negative claim about data flow** ("not passed", "ignored", "never
   applied", "does not constrain"), read both ends — the caller and the
   receiver. Both false findings above were negative claims across files.
3. When the line contradicts the finding, record it as disproven in the review
   document (memo, PR, task) rather than dropping it silently; otherwise the
   next reader trusts the list.

## Negative result

The rest of that review held: the command-tab 422 (`Query(le=100)` on the route),
the contacts selector being ignored by the route, and the filter-blind empty
state were real and were fixed. The rule is not "distrust reviews"; it is
"re-check the line you are about to change".
