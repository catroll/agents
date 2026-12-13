# A root-owned global CLI fails writing a cache inside its own package

## Signal

`honkit build` (honkit 6.2.5 installed globally under
`/usr/local/lib/node_modules`) ended with:

    Error: EACCES: permission denied, mkdir
    '/usr/local/lib/node_modules/honkit/node_modules/flat-cache/.cache'

A partial `_book/` was produced, and because the command was piped through
`tail`, `$?` reported `exit=0` — the pipeline mask, not the build result.

## Why it matters

The failure looks like a permissions problem in the project, but the package's
dependency (`flat-cache`) writes its cache next to its own module, so the cache
location follows the install prefix, not `$HOME` or the project. A partial book
that "looks built" is worse than no book: pages silently go missing.

## Procedure

- Pin the generator in the project as a local devDependency (`npm install
  honkit@6.2.5`) and run `node_modules/.bin/honkit build`; never rely on a
  root-owned global install for a build step.
- Do not trust `cmd | tail` for the exit status. Capture `rc=$?` of the command
  itself, and confirm success with the tool's own success line
  (`generation finished with success`) plus an output count (`_book/*.html`).
- When the generator has no `--cache-dir`, a local install is the only clean fix.

## Negative results

`grep -ril 'honkit\|flat-cache' ~/.agents/lessons` returned nothing; no existing
lesson covered a package-relative cache path.

Date learned: 2026-11-21.

## Update 2026-12-10 — `serve` is stricter than `build`

Under `honkit serve` the same EACCES is fatal: `generatePages` rejects inside a
`Promise.all`, the process exits before it binds, and the client sees no server
at all (curl `000`) with no "Serving book on" line. `build` only prints the
error and leaves a usable `_book/`, which is why the two commands disagree.

Confirmed fix on `honkit` 8.1.0 (newest stable; the global one was 6.2.5) with
`honkit-plugin-mermaid` 0.1.4 as a local devDependency — a newer major than the
global install is fine, check the plugin's `engines.honkit` first. Mermaid needs
the plugin because `@honkit/honkit-plugin-highlight` only logs
`Unknown language: "mermaid"` and downgrades the block to plain text.
