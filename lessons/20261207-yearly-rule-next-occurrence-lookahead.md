# A yearly rule can skip years: scan at least eight years for the next occurrence

Trigger: a "next occurrence / days left" feature silently omits an entry whose
rule does not fire every year — 2 月 29 日, a leap lunar month, a rule with an
offset that lands outside the year.

Cause: the lookup scanned `from.Year()-1 .. from.Year()+2`. A Feb-29 rule has
no occurrence in 2029, 2030 or 2031, so the entry disappeared from the list
until a leap year entered the window (up to eight years: 2096 → 2104).

Fix and check:

- Scan a window that exceeds the rule's worst gap. For Gregorian/lunar yearly
  rules, `year+8` inclusive covers the longest leap gap; anything smaller is a
  latent disappearance.
- When a rule can skip a year by design, decide the product behaviour
  explicitly: leap lunar birthdays fall back to the regular month (common
  practice), Feb-29 either falls back to 3 月 1 日 or is simply skipped that
  year — but the countdown must still find the following real occurrence.
- Regression test with a non-leap "from" year, e.g. 2029-03-01 → 2032-02-29,
  asserting the returned date rather than "not empty".

Seen in GitPIM's anniversaries rewrite (feat. `nextOccurrence` in
`internal/application/anniversaries.go`); the bug never reached the deployed
build because a review pass asked "what if the rule skips a year".
