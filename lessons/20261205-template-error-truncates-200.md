# A template error after the headers are sent is a 200 with a truncated body

Trigger: a rendered HTML page comes back `200` but ends mid-element (a screen
of half a table, a missing `</html>`), there is no error line in the service
log, and the byte size changes with the data — with gin's `Recovery()` enabled
and a handler that writes through `c.Render`.

## What happened

`info-panel/programs` called two template helpers with the wrong shape:

- `{{int .Matched}}` where `Matched` is `int` but the helper is
  `func(int64) string`: `wrong type for value; expected int64; got int`;
- `{{join .ShadowedPaths}}` where `join` was registered as `strings.Join`
  (two arguments): `wrong number of args for join: want 2 got 1`.

Both errors happen while `ExecuteTemplate` is streaming, i.e. after
`WriteHeader(200)` was already called by `c.Status`/`Render`. `gin.Recovery`
then catches the panic, writes a 500 status it cannot send any more, and the
client keeps the partial body with the original 200. Our slog request logger
printed `status=200 ... bytes=21476` and nothing else; the truncation point was
the only clue (`/programs/` returned 37 rows out of 100, and filtered pages
died at the same template action).

## The rule

- A template error is a *runtime* error in the middle of a stream, not an
  error before the first byte. Treat "page ends abruptly" as a template bug.
- The check that catches it is an assertion on the rendered artefact, not on
  the status code: `strings.HasSuffix(strings.TrimSpace(body), "</html>")` on
  the unfiltered page, a filtered page and a paged page. Run the templates
  through the real renderer in a test (`newServer(...)` + `httptest`), because
  a template on disk is not validated until it executes.
- Keep helper argument types aligned with the view struct: either make the
  helper accept the type you store (`int` vs `int64`), or store the type the
  helper wants. Wrapping one-off helpers (`join` with one argument) is safer
  than exposing a stdlib signature to the template language.

## Evidence

`tools/info-panel`: before the fix `/programs/` was 21,476 bytes / 37 rows and
ended inside `<span class="tag warn" title="`; after the fix the page ends with
`</html>`, 100 rows, 56,620 bytes. `TestProgramsPageRendersFully` pins the
`</html>` suffix on `/programs/`, `/programs/?page=3`, `/programs/?via=venv`,
`/programs/?q=firefox` and `/programs/?q=zzz`.

## Related

- `20261205-bash-function-shared-scope-tmp.md` — same turn, the dry-run target
  printed a missing-file error that a `|| true` would have hidden.
