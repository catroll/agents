# A CLI wrapper that appends its shared argument silently returns nothing

**Signal.** `kp get ENTRY` printed an empty line and exited 0, while the same
`keepassxc-cli show …` typed by hand returned the value. After a fix to the
stdin side, every read verb began exiting 1 even though its output was correct.

**Cause 1 — argument slot.** The wrapper appended the shared positional at the
end:

```sh
keepassxc-cli "$@" "$KP_DB"      # kp get E  ->  show -a password E DB
```

`keepassxc-cli` takes the first positional as the database, so the entry name was
read as a vault path and the vault as an entry. Nothing failed loudly, because
every verb was called with `-q` and the wrapper's `sed` accepted empty input.

**Cause 2 — pipefail over a producer group.** The stdin side was

```sh
{ [ -n "$extra" ] && printf '%s\n' "$extra"; } | kpc …
```

When `$extra` was empty the group's last command was the failed `[ -n ]` test, so
the whole pipeline returned 1 under `set -o pipefail` — the command had actually
succeeded.

**Rule.** Wrappers around a CLI that takes "verb + shared positional + caller
positionals" must insert the shared argument **right after the verb**, never at
the end:

```sh
verb="$1"; shift
keepassxc-cli "$verb" "$KP_DB" "$@"        # options may follow the positionals
```

End a stdin-producer group with `true` (`{ …; true; } | cli`), and prove the
wrapper verb by verb against a throwaway vault — an empty string with `rc=0` is
the shape this failure takes, so run the same call un-wrapped and diff the two
before believing either.
