# Plain pip cannot see PyPI on this host

Date: 2026-12-18

## Signal

`make install` in `tools/resume/boss-zhipin` failed with:

```
Looking in links: file:///home/catroll/Resources/PyPI
ERROR: Could not find a version that satisfies the requirement kabi-boss-cli==0.3.6
ERROR: No matching distribution found for kabi-boss-cli==0.3.6
```

PyPI has the package; the host's `~/.config/pip/pip.conf` sets `[install]
no-index = true` and `find-links = file:///home/catroll/Resources/PyPI`.

## Why it matters

A Makefile that runs plain `pip install` assumes an index this host disables.
Adding `--index-url` alone does not help while `no-index` is set. The failure
looks like a missing package rather than a local pip configuration.

## Check and fix

- Inspect with `python3 -m pip config list` or read `~/.config/pip/pip.conf`.
- On this host, use `uv pip install --python <venv>/bin/python ...`; uv reaches
  PyPI without the pip config. Prefer `uv` in project Makefiles here.
- If plain pip is required and network access is allowed, override with
  `PIP_NO_INDEX=0`.
- Verify with `uv pip show <package>` or `python -c "import <package>"`.

## Evidence (2026-12-18)

- `tools/resume/boss-zhipin`: plain `pip install -e '.[dev]'` failed as above.
- `uv pip install --python .venv/bin/python -e '.[dev]'` installed 24 packages;
  `make check` then passed 17 tests.
