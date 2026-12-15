# A route that calls the cached settings getter ignores injected settings

**Signal.** `pytest` is green, yet `git status --short` afterwards lists a new
`data/<state-dir>/state.sqlite3` in the repository, with 0 rows, even though the
test built its app with `Settings(..., state_dir=str(tmp_path / ...))`.

Observed 2026-12-15 on the Winnie phone-sync routes: `data/phone-device-sync`
and `data/phone-contacts-sync` appeared with empty tables after
`apps/api/tests/test_phone_calendar_sync.py` ran, and the test's tmp dirs were
never touched by the state store.

**Cause.** `create_app(settings=...)` injects one `Settings` object into the app,
but the route called the module-level `get_settings()` (an `lru_cache` around
`load_settings()`). That accessor reloads `apps/api/config.yaml` from the
checkout, so the test exercised the *real* config and the *real* relative state
paths. Everything still worked: the writes were valid, just in the wrong place.

**Check that catches it.** After running a suite that touches new state, run
`git status --short` and look for `data/`; also assert on the injected path when
the test can see it. If the suite is green but the repo gained files, the
injection is being bypassed somewhere.

**Fix.** Store the injected object once and read it from the request:

```python
# create_app
app.state.settings = resolved

# route module
def _settings(request: Request) -> Settings:
    injected = getattr(request.app.state, "settings", None)
    return injected if injected is not None else get_settings()
```

Add the new state dirs to `.gitignore` as a second net, but that only hides the
symptom; it does not stop a test from writing real state.

**Negative result.** The same tests passed before and after the fix, so "the
suite is green" is not evidence that the injected configuration was used. The
only signal was the stray directory and its file times.

**Generalise.** With dependency injection, a module-level accessor is a silent
bypass: it resolves at call time, not at construction time. Grep new routes for
`get_settings()`/module globals before believing the injected object is in play,
and delete the test-created state dirs after confirming they are empty.
