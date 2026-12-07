# This host: the vault, in concrete terms

Verified 2026-12-08 on `eqr` (Ubuntu 26.04, KeePassXC 2.7.10).

## Files

| Path | Mode | What it is |
| --- | --- | --- |
| `~/Documents/Mine/KeePass/keepass2.kdbx` | 600 | the vault: KDBX **3.1**, AES-256, KDF **AES 6000 rounds** |
| `~/Documents/Mine/KeePass/keepassxc.secret` | 600 | **the** key file (128-byte binary); the vault opens with it and no master password |
| `~/Documents/Mine/KeePass/keepass.secret` | 600 | legacy 2016 XML key file; **does not open the vault** (`rc=1`), safe to retire |
| `~/Documents/Mine/KeePass/` | 775 | directory; also holds old Windows installers |

`db-info`: 23 groups, 187 entries, recycle bin on, average password 14 chars,
89 weak and 16 reused (the built-in report, not an audit).

The folder is synced to the phone by Nutstore (the `README.md` in it says so).
The vault is **KDBX 3.1 with AES-KDF 6000 rounds**, which is why an eventual
upgrade to KDBX 4 / Argon2id is on the table but not scheduled.

## Credentials for automation

No master password: every command is `--no-password -k keepassxc.secret`. The
wrapper's defaults already do this:

```sh
kp get acme/aliyun-dnsapi
kp verify acme/cloudflare-dnsapi password
```

`KP_PW_FILE` exists for vaults that do have a password, not for this one.

## Entries that other systems depend on

| Entry | Fields | Consumed by |
| --- | --- | --- |
| `acme/aliyun-dnsapi` | username = AccessKeyId, password = AccessKeySecret | `~/.acme.sh/account.conf` (`SAVED_Ali_Key`, `SAVED_Ali_Secret`), hook `dns_ali` for `markjour.com` |
| `acme/cloudflare-dnsapi` | username = `CF_Account_ID`, password = API token | `~/.acme.sh/account.conf` (`SAVED_CF_Token`, `SAVED_CF_Account_ID`), hook `dns_cf` for 14 domains |

The panel `acme-webui` no longer stores its own copy (`dns_providers: []` since
2026-12-07); it delegates to `acme.sh`, which reads `account.conf`. Background:
`tools/woody/docs/coder/tracking-domain-certs.md` in the WLB repo.

Direction of truth: the vault entry is authoritative and `account.conf` is the
runtime cache. A rotation edits `acme/<provider>-dnsapi` first, then
`account.conf`; the reverse (editing `account.conf` first) leaves the vault
recording a key that no longer exists.

**Key rotation is deliberately postponed** (owner decision 2026-12-07, no date).
The old values appeared in a world-readable acme log before that; the log was
truncated and the backup configs deleted, so the only copies now are
`account.conf` and this vault.

## Known weaknesses, in priority order

1. **Key file and vault share a synced folder.** The cloud copy is "vault +
   key", so the sync provider (and anything with access to it) can open it.
   Planned fix: task `E-11` on the board (move the key file out, tighten the
   directory to 700, re-verify the phone). Owner asked to go slowly, so this is
   recorded, not executed.
2. **KDBX 3.1 / AES-KDF 6000** — cheap to brute-force if the file ever leaks
   together with the key file. Upgrade path is GUI-only (§11 in workflows).
3. **No master password.** Anyone who can read the key file can open the vault.
   That is the price of unattended automation; the key file's 600 mode is the
   only boundary.
4. **`keepass.secret`** is a dead key file; keep it out of backups once the
   owner agrees.
5. GUI is 2.7.10 from apt; 2.8.0 exists as a snap. Not changed — a GUI upgrade
   is a separate, owner-approved step.

## Backups

`kp backup` writes to `~/.local/state/keepass-backups/` and reopens the copy to
check it. A useful backup set is three things, stored separately: the `.kdbx`,
the key file, and nothing that reveals where the other two are.

## Phone side

The sync client presents the same two files. On Android, KeePassDX or KeePassXC
opens the vault with the key file that is already in the folder — which is
exactly the weakness in item 1. If the key file moves, the phone needs it too,
so any move is a two-device change.
