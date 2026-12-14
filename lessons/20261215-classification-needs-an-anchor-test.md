# "Which lessons belong to project X" is unstable until the test names an anchor

## Signal

The same 233 lesson files were classified by eight agents three times:

| Pass | Prompt | Project assignments |
| --- | --- | --- |
| 1 | "project-related or global", project list with examples | 71 |
| 2 | same, plus "a general rule stays global" | 18 |
| 3 | "quote a path inside the project's tree that the bug or fix touches" | 82 |

Each pass was internally consistent and each returned every file. None was a
bug: "project-related" was simply undefined, and every agent resolved the
ambiguity differently (is a generic PyYAML rule that bit one repo a "project
lesson"? is host Caddy config, noticed while deploying app Y, Y's?).

## Cause

A label whose only definition is an adjective ("related", "relevant", "ours")
gets decided by association, and association varies with how the prompt is
phrased. The corpus did not change between passes.

## Rule

- Before classifying, write the inclusion test as a checkable predicate, e.g.
  "the file names a path/script/table inside the project's tree, and that is
  where the fix goes", plus an explicit exclusion list (shared host
  infrastructure, vendor APIs, tooling, throwaway scripts).
- Make the output carry the evidence that satisfies the predicate ("quote the
  anchor"). Items without a quotable anchor default to the other bucket.
- Run one small overlapping slice twice; if the two passes disagree by more
  than a few percent, the rubric is the thing to fix, not the corpus — a 4x
  spread (71 vs 18) means the answer is in the definition, not the data.

## Negative result

Making the rubric stricter did not converge on the truth; it converged on a
different rule. Only the anchored version could be checked against the files,
and that check is what caught a bullet pointing at a filename that does not
exist (`20261207-synthetic-etag-…` for `20261120-synthetic-etag-…`).
