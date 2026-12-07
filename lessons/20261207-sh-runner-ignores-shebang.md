# `sh scripts/x.sh` runs a bash script under dash and loses `${BASH_SOURCE[0]}`

2026-12-07, `tools/vikunja/Makefile`.

## Signal

```
make check
sh scripts/tests/test-install.sh
scripts/tests/test-install.sh: 8: Bad substitution
sh: 0: cannot open //scripts/*.sh: No such file
```

The script starts with `#!/usr/bin/env bash` and works when run as
`./scripts/tests/test-install.sh`. Only the Makefile invocation failed.

## Cause

A Makefile recipe that says `sh scripts/x.sh` chooses the interpreter itself and
ignores the shebang, so the file runs under `/bin/sh` (dash on Ubuntu). Bash-only
syntax then either errors (`${BASH_SOURCE[0]}`, `[[ … ]]`) or, worse, silently
resolves `${BASH_SOURCE[0]}` to nothing and `$(dirname …)` becomes `/`, which is
how the `//scripts/*.sh` path appeared: the loop ran against the filesystem root
instead of the project.

## Fix and check

- In the recipe, invoke the script through its shebang: `./scripts/x.sh` (or
  `bash scripts/x.sh` when it must not be executable).
- `make help`/`make check` are only proof if the target actually runs the script:
  a "passing" target that shells out with `sh` can fail before the first
  assertion. Run the target once after adding it, and prefer the direct call in
  the test script too (`bash -n` for syntax, not `sh -n`).
- Grep for the pattern before committing: `grep -rn 'sh scripts/' Makefile`.
