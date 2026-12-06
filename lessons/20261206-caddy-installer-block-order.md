# A per-project Caddyfile installer moves its block, and neighbours' diffs cry wolf

Trigger: `make caddy-diff` reports drift for a project nobody touched, right
after a *different* project was deployed. The whole-file diff shows the block
being deleted from one place and re-added at the end.

Cause: every project on this host installs its site block the same way — strip
its own `# >>> name` … `# <<< name` markers, then append the block at the end of
`/etc/caddy/Caddyfile`. So "last installer wins the position": running project
B's installer moves B's block after A's, and A's next `diff` (which composes
"live minus my block, plus my block at the end") no longer matches. Nothing is
semantically wrong, but a check that cries wolf gets ignored.

Do:

- `diff` compares **this block's content** with the rendered block, not the
  whole file and not the position: extract between the markers and `diff` that.
  Report "block is missing" separately, so a removed block is still a failure.
- `install` compares before writing; when the block already matches, exit
  without rewriting. Rewriting an identical block is what reorders the file and
  reloads Caddy for nothing.
- When the block does change, **splice it in place**: print the file, and on the
  begin marker substitute the rendered block instead of buffering the rest for
  an append (`awk` that prints as it goes). Buffering the non-block lines and
  printing them in `END` puts the new block first, not where the markers were;
  that mistake is easy to ship because the file stays valid.
- When a neighbour's block does need to move, re-run that project's installer
  rather than editing `/etc/caddy/Caddyfile` by hand, and expect the other
  projects' diffs to stay quiet afterwards.

Evidence (2026-12-06, gitpim): after installing the GitPIM block, contact's
`make caddy-diff` failed with a whole-file diff ending in `# <<< gitpim`, and
re-running GitPIM's own `make caddy-install` moved the block again. Making the
diff block-scoped and the install a no-op when unchanged was not enough: the
next content edit still rewrote the file with the block appended. The first
in-place attempt buffered the other lines into `END` and emitted the new block
first — caught with a synthetic Caddyfile holding `alpha`/`gitpim`/`zulu` blocks,
where the order came out `gitpim, alpha, zulu` instead of `alpha, gitpim, zulu`.
After the awk printed in place, the real edit kept the block at its line
(`# >>> acme-webui`, `info-panel`, `certmon`, `gitpim`, `contact`) and both
`make caddy-diff` calls stayed green.
