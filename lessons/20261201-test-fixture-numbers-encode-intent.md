# A repeated test fixture number can encode two different intents

Symptom (2026-12-01, billiontok): after raising a plan quota from 12,000,000 to
20,000,000, `make check` failed with

    invalid input: upstream capacity is 18000000 quota, 0 already allocated

because tests seed a demo upstream with `UpsertDemoAccount(..., 20_000_000)` and
`capacity_ratio_bp=9000` gives an 18,000,000 capacity.

The first fix — `sed` replacing every `20_000_000` seed with `40_000_000` — made
`TestCapacityOwnershipAndOrderIdempotency` fail the other way:

    capacity guard accepted an oversized key

That test relies on the tight 18M capacity: key quotas come from CNY cents ×
`quota_per_yuan` (1000 → 5M, 4000 → 20M), so `held 5M + 20M > 18M` is what the
guard rejects. The same literal was "plenty of headroom" in three tests and
"just below the boundary" in one.

What to do instead:

- Read every occurrence's assertion before replacing a repeated numeric fixture.
  A file-wide `sed` can invert a guard test while the package still compiles.
- After changing a fixture, run the specific test that asserts rejection; an
  "accepted" failure means the fixture was raised past the boundary — restore
  that occurrence, do not raise it further.
- When a derived value changes (ratio or price feeds quota), grep the tests for
  the old derived number and the seed that produces capacity, both directions.
