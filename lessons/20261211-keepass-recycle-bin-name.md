# KeepassXC recycle-bin name is per-vault, not a constant

**Signal:** a script that lists or filters vault entries "except the recycle
bin" hides real rows (or keeps deleted ones) with no error, because it matched
a hardcoded folder name.

`keepassxc-cli` has no recycle-bin flag on `ls` or `export`: the bin is an
ordinary group whose name is stored in the database. The KeePassXC default is
`回收站`, but `keepass2.kdbx` on `eqr` names it `垃圾桶`. A filter on the
default string therefore missed the bin completely.

Check before filtering: read the group names from the data (`kp ls`, or
`export -f csv` and print the distinct first-level groups), then decide. The
safe default is to list every entry and filter only on a group the caller
passes explicitly; a "hide the bin" mode needs the actual bin name from the
database, never a guessed constant.

Verified 2026-12-11 on `eqr`, vault `keepass2.kdbx` (190 entries, bin group
`keepass2/垃圾桶`), while building `scripts/list-local-accounts.py` in the
`winnie` checkout.
