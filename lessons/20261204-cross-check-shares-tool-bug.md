# When a cross-check disagrees on most rows, the checker is the suspect

Date: 2026-12-04

## Symptom

Verifying a new PATH-inventory tool (`tools/pathtracker`) against `dpkg-query -S`,
a 25-row random sample reported **23 mismatches** — e.g. `hp-levels` "expected
hplip, dpkg says /usr/bin/hp-levels". A second check flagged 10 of 12
`archive_source` claims as wrong even though `apt-cache policy netpbm` clearly
listed the Ubuntu mirror.

## Cause

Both "findings" were in the verification script, not the tool:

1. `line.partition(": ")` on `package: /path` yields `(package, sep, path)`; the
   script stored `path -> path`, so every comparison failed and the fallback
   printed a path where a package was expected.
2. The second script tested archive membership with
   `any(h in out for h in ("ubuntu.com", "ubuntu-archive"))` — the exact
   hostname heuristic the tool had just been fixed to stop using (a mirror is
   still the Ubuntu archive; correctness comes from the Release file's
   `Origin`). The checker reproduced the bug the tool no longer had.

## Rule

- Write the checker against an **independent** source (the `.Packages` index
  files, `snap list`, `dpkg -S` on the literal PATH entry) and run it first on a
  case whose answer is already known, before trusting a bulk verdict.
- A verification harness that disagrees with the subject on more than a few
  percent of a random sample is broken until proven otherwise: print one full
  raw record side by side and compare field by field before reporting anything.
- Do not re-derive the subject's rule in the checker with a copy of the code
  path it uses; that turns a shared bug into a false "all clear".

## Check

```sh
# known answer first: /usr/bin/awk is an alternatives link to gawk
dpkg-query -S /usr/bin/awk || dpkg-query -S /usr/bin/gawk
```

If the checker cannot reproduce this one documented fact, fix the checker.

## Negative result

After fixing the checker, the same samples reported 0 discrepancies:
195/195 non-apt rows unowned by dpkg, 0/40 archive claims wrong, 10/10 snap rows
present in `snap list`. The two "mismatches" that survived were real and
meaningful: `apt_package` tracks the package owning the PATH entry, while the
`real_path` target can belong to a different package (`cksum`: coreutils-from-uutils
→ rust-coreutils). That distinction is now documented in the tool.

## Scope

Global: applies to any task that verifies one implementation with another script.
