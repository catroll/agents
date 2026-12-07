# keepassxc-cli reference (verified on 2.7.10)

Every command below was run against a throwaway vault on 2026-12-07. Where an
exit code or a prompt is mentioned, it was observed, not assumed.

## Global options

| Option | Meaning |
| --- | --- |
| `-q, --quiet` | Silences prompts and "success" messages; errors are still silent |
| `-k, --key-file PATH` | Key file to unlock the database |
| `--no-password` | Do not use a master password (key file or YubiKey only) |
| `-y, --yubikey SLOT[:SERIAL]` | Challenge-response slot, e.g. `-y 1:7370001` |
| `--set-key-file PATH` | Set a key file (`db-create`, `db-edit`, `import`) |
| `-h, --help` | Usage; note the subcommand comes before its options |

Wrong syntax order matters: `keepassxc-cli -q ls` fails with `无效命令 <keyfile>`
because the first positional is taken as the subcommand. Always
`keepassxc-cli VERB [options] DB [positionals]`.

## Exit codes and silent failures

| Situation | rc | Output |
| --- | --- | --- |
| Wrong master password | 1 | nothing at all |
| Missing key file / wrong key file | 1 | nothing |
| Vault file missing | 1 | error text |
| Entry not found | 1 | `未找到条目 …` |
| Group not found | 1 | `找不到群组 …` |
| `db-edit` with wrong credentials | **0** | error text, database untouched |
| `rmdir` a group with entries | **0** | nothing — the group goes to the recycle bin |
| `mv` into the group it is already in | 1 | `条目已位于群组 …` |

Always check `$?`. A script that only greps output will treat a failed unlock as
an empty database.

## Prompt sequences (stdin order)

| Command | Prompts | stdin lines needed |
| --- | --- | --- |
| `db-create -p` | password, repeat | 2 |
| `db-create -p --set-key-file K` | password, repeat | 2 |
| `db-edit -p` | unlock, new password, repeat | 3 |
| `db-edit --set-key-file K` | unlock | 1 |
| `db-edit --unset-password` | unlock | 1 |
| `add -p` (no vault password) | entry password | 1 |
| `add -p` (vault password) | unlock, entry password | 2 |
| `edit -p` | unlock, new entry password | 2 |
| any read command | unlock | 1 |

`add -p` and `edit -p` do **not** ask for confirmation of the entry password.

## Databases

```sh
keepassxc-cli db-create -p vault.kdbx                 # KDBX 4.1
keepassxc-cli db-create --set-key-file key.bin vault.kdbx
keepassxc-cli db-edit -p vault.kdbx                   # change master password
keepassxc-cli db-edit --set-key-file new.bin vault.kdbx
keepassxc-cli db-edit --unset-password vault.kdbx
keepassxc-cli db-info -q vault.kdbx                   # cipher, KDF, counts
```

`db-create` writes **KDBX 4.1**. `import` writes **KDBX 3.1**. `merge` keeps the
target's format. There is no CLI command to upgrade 3.1 → 4.1; that is the GUI's
"Database settings → Compatibility" or a GUI save of an imported file.

`db-edit` changes take effect immediately: after `--set-key-file new.bin` the old
key file stops working, and after `--unset-password` the vault opens with the key
file alone.

## Entries

```sh
keepassxc-cli ls -R -f -q vault.kdbx                  # one path per line
keepassxc-cli ls -q vault.kdbx GROUP
keepassxc-cli search -q vault.kdbx TERM               # title/user/URL, case-insensitive
keepassxc-cli show -q vault.kdbx ENTRY                # summary, password masked
keepassxc-cli show -q -a password vault.kdbx ENTRY    # plaintext (no -s needed!)
keepassxc-cli show -q -s -a password vault.kdbx ENTRY # same
keepassxc-cli show -q --all -s vault.kdbx ENTRY       # every field, plaintext
keepassxc-cli show -q -t vault.kdbx ENTRY             # current TOTP code
keepassxc-cli show -q --show-attachments vault.kdbx ENTRY
```

- `-a` may be repeated; each prints one line, so `-a username -a password` gives
  username then password.
- The summary (`show` without `-a`) prints `Password: PROTECTED`.
- Custom attributes are ordinary fields: `-a CF_Token` and `--all` both print
  them. The CLI can **read** custom attributes but not create or edit them —
  `edit` has no attribute option. Use the GUI or an XML import.

```sh
keepassxc-cli add -q -u USER --url URL --notes TEXT vault.kdbx GROUP/ENTRY   # empty password
keepassxc-cli add -q -p -u USER vault.kdbx GROUP/ENTRY                       # prompt once
keepassxc-cli add -q -g -L 32 vault.kdbx GROUP/ENTRY                         # generated
keepassxc-cli edit -q -u USER --notes TEXT vault.kdbx ENTRY
keepassxc-cli edit -q -p vault.kdbx ENTRY
keepassxc-cli rm -q vault.kdbx ENTRY                  # to the recycle bin
keepassxc-cli mv -q vault.kdbx ENTRY GROUP
keepassxc-cli mkdir -q vault.kdbx GROUP               # parents must exist
keepassxc-cli rmdir -q vault.kdbx GROUP                # recursive, silent, rc=0
```

`add` to `GROUP/ENTRY` fails when `GROUP` does not exist; `mkdir a/b/c` fails
when `a/b` does not exist.

## Attachments (certificates, key files)

```sh
keepassxc-cli attachment-import -q -f vault.kdbx ENTRY NAME FILE
keepassxc-cli attachment-export -q vault.kdbx ENTRY NAME OUT   # overwrites OUT
keepassxc-cli attachment-rm -q vault.kdbx ENTRY NAME
```

## Clipboard

```sh
keepassxc-cli clip -q vault.kdbx ENTRY 30
```

Needs a clipboard program: on this host it fails with
`所有剪贴板程序都已失败。已尝试 wl-copy` because `wl-clipboard` is not installed.
Use `show -a password` or the wrapper instead.

## Generators and audit

```sh
keepassxc-cli generate -L 24 -U -n -s -x 'Il1O0'      # random password
keepassxc-cli diceware -W 6                           # default 7 words
keepassxc-cli estimate 'passphrase or password'       # 长度 / 熵 / Log10
keepassxc-cli analyze -q vault.kdbx                   # needs --hibp FILE
```

`analyze` without `--hibp` prints `未找到 HIBP 文件` and checks nothing locally;
there is no bundled breach file on this host.

## Export / import

```sh
keepassxc-cli export -q -f xml vault.kdbx  > dump.xml
keepassxc-cli export -q -f csv vault.kdbx  > dump.csv   # plaintext passwords!
keepassxc-cli export -q -f html vault.kdbx > dump.html
keepassxc-cli import -q --set-key-file key.bin in.xml vault.kdbx
```

`import` builds a **new** database; it cannot add to one that exists
(`文件 vault.kdbx 已存在`). Its argument order is `xml database`, and its
credential options are `--set-key-file` / `-p` (it rejects `--no-password`).

### The top-group trap

The single top-level `<Group>` in the XML becomes the imported database's root
container, so everything inside it moves up one level:

| XML shape | Result in the imported vault |
| --- | --- |
| `Root > acme > entry` | entries at the vault **root** |
| `Root > Host > acme > entry` | `acme/` at the root |

Always wrap the intended group in one more dummy group.

## Merge

```sh
# dry run first; -k/--no-password describe the TARGET, --*-from the SOURCE
keepassxc-cli merge -d -k target.key --no-password-from vault.kdbx source.kdbx
keepassxc-cli merge -k target.key --no-password-from vault.kdbx source.kdbx
keepassxc-cli merge -s vault-a.kdbx vault-b.kdbx     # same credentials both
```

Dry-run output lists each change (`创建缺少的 X` / `从旧来源 … 同步` /
`从新来源 … 同步`) and ends with `合并操作未修改数据库。` The exit code is 0 for a
successful dry run, 1 when either database cannot be opened. Conflicts are
resolved by last-modified time; a history conflict prints
`contains conflicting changes - conflict resolution may lose data!` on stderr and
the merge still succeeds.

Merging a KDBX 3.x source into a KDBX 4.1 target keeps the target at 4.1; merging
into a 3.1 target keeps 3.1.

## Key files

- A KeePassXC-generated `.keyx` (XML) is the long-term format.
- A 32-byte random file works but is the legacy format: KeepassXC prints
  `您使用的是旧版密钥文件格式，KeePassXC 可能会在将来停止对它的支持。`
  (seen during a merge, on the raw key file).
- A key file is not referenced by the database; whoever opens the vault must
  supply it. Losing it means losing the vault.

## `open` / `close`

`keepassxc-cli open vault.kdbx` unlocks, prints nothing and exits 0 — there is no
interactive session behind it. `close` prints no usage; neither is needed for
scripted use.
