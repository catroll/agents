# Installer scripts: a bare temp variable in a helper deletes the caller's file

Triggers, both seen in the same script in one session:

1. `cat: /tmp/tmp.aB3dE: No such file or directory` from an installer step that
   had already printed its success line, with no other error and exit 1.
2. `install: '/repo/bin/server' and '/repo/bin/server' are the same file` when
   the installer's default source path equals its destination (`--bin` omitted).

## 1. Non-local variable in a bash helper

```sh
install_block() {
	tmp=$(mktemp)          # no `local`: this is the *caller's* variable
	compose_something >"$tmp"
	cat "$tmp"
	rm -f "$tmp"
}
...
tmp=$(mktemp)
install_block >"$tmp"     # redirection expanded BEFORE the function runs
apply_file "$tmp"         # $tmp now names the file the helper just deleted
```

Redirections are expanded before the command runs, so the caller's file path is
captured first; the helper then reassigns the same variable name and removes
its own scratch file, leaving the caller pointing at a deleted path. `bash -n`
passes, `shellcheck` is quiet, and the failure only appears on the branch where
both the caller and the helper need a temp file.

Checks that catch it:

- Start every function that creates scratch files with `local <name>`; grep for
  assignments to shared names inside functions: `grep -nE '^\s+[a-z_]+=.*mktemp'`
  and confirm each is declared `local`.
- Exercise the script end-to-end against a file instead of trusting a dry run:
  `CADDYFILE=$(mktemp) scripts/install-*.sh install`, twice (idempotence), then
  `diff` and `uninstall`.

## 2. Installing a file onto itself

An installer whose destination defaults to the same path it reads from
(`BIN_SRC=$PROJECT_DIR/bin/server`, `BIN=$PROJECT_DIR/bin/server`) dies on the
built-in `install`, because source and target are the same inode:

```sh
if [ "$(realpath -m "$BIN_SRC")" = "$(realpath -m "$BIN")" ]; then
	run chmod 0755 "$BIN"
else
	run install -m 0755 "$BIN_SRC" "$BIN"
fi
```

A `--dry-run` that only echoes commands cannot catch either case: the paths look
fine, the conflict only exists when the command really runs. Run `install`
once for real on a scratch target before writing the report.
