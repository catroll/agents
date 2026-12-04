# Run `make test`, not raw `unittest discover`, before calling a suite red

Observed 2026-12-04 (staticize, markjour SEO change). After editing templates
and generators:

```
uv run python -m unittest discover -s tests -q
Ran 277 tests in 5.5s
FAILED (failures=36, errors=3)
```

Every failure was `AssertionError: 401 != 200` from `tests/test_admin_restart.py`
and `tests/test_publish_state.py`. The suite was not broken — the admin test
classes authenticate by setting `admin_config.Config.PASSWORD = ''`, and the
Flask test client then still 401s unless the admin auth path is disabled the way
the project's own target does it:

```
make test
# ADMIN_PASSWORD= ADMIN_TRUST_PROXY_AUTH=0 $(PYTHON) -m unittest discover -s tests
Ran 277 tests in 6.0s
OK (skipped=1)
```

The Makefile target exists precisely because some suites read environment
variables at import time. A raw `unittest discover` skips that contract and
turns an environment difference into what looks like a code regression.

## The check that catches it next time

Compare against the tree **before** the change with the same command, not just
re-run after:

```
git stash -q
uv run python -m unittest discover -s tests -q 2>&1 \
  | grep -E '^(FAIL|ERROR):' | sed 's/ (.*//' | sort > /tmp/before.txt
git stash pop -q
# ...make the change, then run with the SAME command...
uv run python -m unittest discover -s tests -q 2>&1 \
  | grep -E '^(FAIL|ERROR):' | sed 's/ (.*//' | sort > /tmp/after.txt
diff /tmp/before.txt /tmp/after.txt
```

If `before` is already full of failures, the command does not match the
project's test contract — read the `test:` target before blaming the change.
Here the baseline had 41 failures and the change removed 2 of them, which is
what proved the change was not the cause.

Rule: before reporting a test suite as failing, run the project's documented
test entry point (`make test`, `make check`, `tools/ci.sh`) and diff the
failure set against the pre-change tree.
