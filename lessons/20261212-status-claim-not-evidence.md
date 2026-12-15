# A status table said "implemented" for features the code did not have

While merging two specs, one project's status table said the directory filter
was "已提供" and its security table stated a 30/min per-IP listing limit. The
v0.1 tree had only a sidebar-tree filter and no limiter at all; the binary was
38.5 MB against its own "<30 MB" budget, `healthz` returned a root count rather
than per-root status, and there was no read semaphore, no pagination, no
`pushState` and no keyboard shortcuts. Copying that table into the merged
requirements would have turned nine claims into nine false statements, each one
a thing the next session would build on.

## The check

For every "implemented" / "done" row, name the artefact that proves it *before*
repeating it:

    grep -n '<route>' internal/server/server.go          # the handler exists
    grep -rn 'rate|limit|semaphore' internal/            # absence is a search result
    grep -n 'id="<feature>"' internal/server/web/*.html  # the UI control exists
    ls -l bin/ ; go test ./...                            # budgets are measured

Record the disposition with the evidence ("not found in the tree as of
2026-12-12"), not just "not done", so the check can be re-run.

## Negative result

The feature may exist under another name: the directory filter was
`tree-filter`, which a search for "filter" found and a search for "directory"
missed. Grep the behaviour (input element, handler, route), then read the
template — do not conclude absence from one noun.

## Scope

Status tables, changelogs, README feature lists, "落地状态" sections, review
tables. A claim in a document is a hypothesis; the document is what the next
session trusts instead of checking.

A negative row goes stale the same way: a "未达标" claim is a measurement, not
a fact about the code. The 38.5 MB entry above was re-measured three days later
at 27.4 MB against the same "<30 MB" budget, so a plan to shrink the binary
would have been work on a phantom gap. Re-run the budget command before
planning to close a miss.
