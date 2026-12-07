# Adding entries to an existing KDBX: import creates, merge merges, and the top XML group is consumed

**Signals.**

```
$ keepassxc-cli import --help
用法：keepassxc-cli [选项] xml database        # xml first, database second
$ keepassxc-cli import -q db.kdbx out.xml
文件 db.kdbx 已存在。                            # wrong order: db treated as the XML
$ keepassxc-cli import --no-password ...
未知选项"no-password"。                          # import takes --set-key-file, not --no-password
```

**What import actually does.** It builds a *new* database from the XML; it
cannot add to an existing one. Use `merge` for that. Merge's options are
split by side: `-k/--no-password` describe the target (`database`),
`--key-file-from/--no-password-from` describe the source (`database2`).

**The group trap that costs a restore.** The single top-level `<Group>` in the
XML is treated as the imported database's root container, not as a group to
create. A file shaped `Root > Host > acme > entry` therefore produced a
top-level `acme/` group; a file shaped `Root > acme > entry` put the entries at
the **vault root** after merge. Always wrap once more than you think you need:

```xml
<Root><Group><Name>root</Name>
  <Group><Name>acme</Name><Entry>…</Entry></Group>
</Group></Root>
```

**Verified procedure** (KeePassXC 2.7.10, key-file-only vault, no password):

```bash
head -c 32 /dev/urandom > /tmp/kpwork/tmp.key && chmod 600 /tmp/kpwork/tmp.key
keepassxc-cli import -q --set-key-file /tmp/kpwork/tmp.key seed.xml seed.kdbx
keepassxc-cli merge -q -k vault.key --no-password \
  --key-file-from /tmp/kpwork/tmp.key --no-password-from vault.kdbx seed.kdbx
```

Take the backup *before* the merge, dry-run with `-d` when unsure, and verify
by comparing SHA-256 of `show -a password` against the source value — print the
boolean, never the value. A wrong merge is silent: exit code 0, entries in the
wrong place, nothing to warn you.

**Related.** Sourcing values into the XML is a "build a secrets file" step:
write it under a tmpfs path at 0600, delete it afterwards, and never let the
values reach stdout on the way (see `20261117-printing-secret-material.md`).
