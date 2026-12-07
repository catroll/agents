---
name: keepass
description: Operate a KeePassXC vault from the shell — read a stored secret into a script, add or rotate an entry, keep TOTP and certificate attachments, import or merge XML, back up, and recover from sync conflicts. Use when a task touches the KeePass database or a secret that lives in it (API key, password, SSH or TLS key, TOTP code), when a config file needs a credential, or when the vault must be audited, backed up or merged.
whenToUse: Reading a credential for a script or config, adding or rotating a
  stored secret, attaching a certificate or key, generating an OTP, importing
  entries in bulk, merging two databases, or back up / restore / recovery work.
---

# KeePassXC vault operations

`keepassxc-cli` (2.7.10 here) with one vault per machine. The wrapper
`scripts/kp` in this directory fixes the paths, the key file and quiet mode, and
adds the two safety habits below. Every command in this skill was run against a
throwaway vault; the exact outputs and exit codes are in the references.

## The vault is the single source of truth

Owner instruction, 2026-12-08: **every key, password, token, recovery code and
private key lives in this vault**, and the vault entry is the authoritative
copy. Config files, environment files and app databases are *derived* — they may
hold a working copy, never the only copy.

- **New secret → entry first.** Create the entry, then wire the consumer to read
  it. Do not paste a value into a config file because it is quicker; that file
  becomes the second source, and the next rotation leaves one of them stale.
- **A secret found only in a config file is a bug.** Add the entry, regenerate
  the consumer from the vault, verify the consumer works, then delete the stray
  copy. Do not delete first.
- **Runtime copies are allowed and must be labelled as such** — for example
  `~/.acme.sh/account.conf` (the `SAVED_*` values), generated env files,
  `.npmrc`. They are caches: a rotation updates the vault entry first, then
  every cache.
- **No second store.** No dotenv side-files, no notes app, no ticket
  attachments, no "temporary" plaintext on a scratch disk. A pointer to the
  entry path is fine; the value is not.
- **What cannot be exported still gets an entry** — FIDO2 tokens, TPM-bound
  keys, recovery codes on paper. The entry records where the material lives and
  what it protects; the material itself stays where it is.
- **Every new service, host or deployment starts with its entry**, so the vault
  answers "what does this machine need" without reading the machine.

## Quick start (this host)

```sh
kp get acme/aliyun-dnsapi              # password field of an entry
kp get acme/cloudflare-dnsapi          # same for the Cloudflare token
kp verify acme/aliyun-dnsapi password  # sha256 + length, safe to paste
kp ls                                  # every entry, one path per line
```

Defaults: vault `~/Documents/Mine/KeePass/keepass2.kdbx`, key file
`keepassxc.secret` beside it, no master password. Override with `KP_DB`,
`KP_KEY`, `KP_PW_FILE`. Details in [references/this-host.md](references/this-host.md).

## Three rules

1. **Never print a secret you do not need.** To check a value, compare hashes:
   `kp verify ENTRY ATTR` prints only `sha256=…` and the length. A secret that
   reaches stdout is in the transcript, the shell history or a log.
2. **Every failure is silent until the exit code.** A wrong password gives
   `rc=1` and no message; `db-edit` prints an error and still exits `0`. Check
   `$?` and re-read the value afterwards.
3. **Back up before a write.** `kp backup` writes a 0600 copy under
   `~/.local/state/keepass-backups/` and reopens it to prove it is intact.

## Unlock matrix

| Vault credentials | keepassxc-cli flags | Prompt lines on stdin |
| --- | --- | --- |
| password | *(none)* | 1 (the password) |
| key file only | `--no-password -k KEY` | 0 |
| password + key file | `-k KEY` | 1 (the password) |
| YubiKey challenge-response | `-y slot[:serial]` | 0 |

Missing either half of a two-factor vault fails `rc=1` with no output, which is
why the wrapper always takes the whole credential set from the environment.

## Verbs

| Wrapper | Raw command | Notes |
| --- | --- | --- |
| `kp info` | `db-info` | KDF, counts, format version |
| `kp ls [GROUP]` | `ls -R -f` | one path per line, `[空]` marks an empty group |
| `kp find TERM` | `search` | case-insensitive, matches title/user/URL |
| `kp get ENTRY [ATTR]` | `show -q -s -a ATTR` | default `password` |
| `kp user ENTRY` | `show -a username` | identifier column |
| `kp otp ENTRY` | `show -t` | current TOTP |
| `kp verify ENTRY ATTR` | `show -a ATTR` + `sha256sum` | never prints the value |
| `kp add ENTRY -u U --url … --notes …` | `add -p` | password from stdin or prompt; `-g` generates |
| `kp set-pw ENTRY` | `edit -p` | replaces the password field |
| `kp rm ENTRY [-y]` | `rm` | moves to the recycle bin, not permanent |
| `kp mv ENTRY GROUP` | `mv` | target group must exist |
| `kp mkdir GROUP` | `mkdir` | no parent creation |
| `kp attach-in/-out` | `attachment-import/-export` | certificates, key files |
| `kp backup [DIR]` | `cp` + `db-info` | verified copy |
| `kp gen [LEN]` | `generate` | excludes `Il1O0` by default |

Raw syntax and every option: [references/cli-reference.md](references/cli-reference.md).

## Seven ways to lose data

1. `rmdir GROUP` deletes the group **with every entry below it**, silently,
   `rc=0`, into `回收站/`. There is no "group is not empty" error.
2. `export -f csv` writes every password in plaintext; `show -a password`
   prints plaintext even without `-s`.
3. `import` builds a **new KDBX 3.1** database and consumes the single
   top-level XML group, so entries land one level higher than written.
4. `merge` keeps the target's format and resolves conflicts by last modified
   time; a history conflict only warns on stderr.
5. `mkdir a/b/c` and `add group/entry` fail when the parent group is missing.
6. `clip` needs `wl-copy`; without it every clipboard program fails.
7. A 32-byte random key file is the legacy format — KeepassXC warns and may
   drop support. Prefer a key file generated by the KeePassXC GUI.

## Where the details are

- [references/cli-reference.md](references/cli-reference.md) — every subcommand,
  option, prompt sequence and exit code, verified on a throwaway vault.
- [references/workflows.md](references/workflows.md) — read, add, rotate, attach,
  TOTP, bulk import, backup/restore, lost key file, sync conflict, format
  upgrade, multiple vaults, scripting.
- [references/this-host.md](references/this-host.md) — this machine's paths,
  entries, permissions, and the open decision about the key file.
- `scripts/kp` — the wrapper; `KP_PW_FILE` switches it to password vaults.
