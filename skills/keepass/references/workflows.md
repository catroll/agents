# Workflows

Recipes for the situations that actually come up. Commands use the wrapper `kp`
from this skill; the raw equivalent is in [cli-reference.md](cli-reference.md).

**The vault is the single source of truth.** Every recipe below starts from the
vault entry. A config file, env file or app database may hold a value copied out
of it, but that copy is a cache: it does not authorise the secret, it cannot be
rotated independently, and it must be regenerated after a rotation.

## 1. Read a secret into a script or a config

Never print the value just to prove it exists, and never leave it in the
terminal scrollback.

```sh
# into an environment variable for one process
CF_TOKEN=$(kp get acme/cloudflare-dnsapi) \
  ./deploy.sh

# into a file the program expects (0600, deleted when done)
umask 077
kp get acme/aliyun-dnsapi > /run/user/$(id -u)/ali.key
trap 'rm -f /run/user/$(id -u)/ali.key' EXIT

# compare without revealing
kp verify acme/aliyun-dnsapi password
# entry=acme/aliyun-dnsapi attr=password len=30 sha256=…
```

If a value must be compared against a known one, compare `sha256` digests, not
strings in a log. `kp verify` exists for exactly this.

## 2. Add a credential

Identifiers go in the username field, secrets in the password field, and the
operational context (who uses it, what scope, when it rotates) in Notes.

```sh
kp mkdir partners                       # parent groups must exist
kp add partners/example-api -u 'key-id-123' --url https://example.com/settings
# prompts for the secret, or:  printf '%s\n' "$SECRET" | kp add …
```

For more than one secret per entry, the CLI cannot add custom attributes. Either
put the second value in Notes, or build the entry with an XML import (§6) where
`<Key>CF_Token</Key>` is just another `<String>`.

## 3. Rotate a credential

Order matters: the vault is the record, the consumers are derived from it.

1. Create the new key at the provider (old one still valid).
2. `kp set-pw ENTRY` (or edit the username field first with
   `keepassxc-cli edit -u NEW_ID …`).
3. Update every consumer from the vault — on this host that is
   `~/.acme.sh/account.conf` for the DNS keys (see
   [this-host.md](this-host.md)).
4. Prove the consumer works before revoking: run the real operation
   (`acme.sh --cron`, an API call) and check its log.
5. Revoke the old key at the provider.
6. `kp backup`.

Never "update the vault later": an unrevoked old key with no record is the worst
state.

## 4. Store a certificate or private key

```sh
kp attach-in acme/markjour-fullchain fullchain.pem ./fullchain.pem
kp attach-in acme/markjour-privkey  markjour.key   ./markjour.key
kp attach-out acme/markjour-privkey markjour.key   /run/user/$(id -u)/markjour.key
chmod 600 /run/user/$(id -u)/markjour.key
```

`attachment-export` overwrites the target silently, and `attachment-import -f`
overwrites an existing attachment with the same name. Keep the attachment name
stable (`fullchain.pem`) so scripts can find it.

## 5. TOTP

Setup is a GUI or XML job — the CLI only reads codes and shows the stored URL.

- GUI: entry → Advanced → Additional attributes → add `otp` with the
  `otpauth://totp/…` URL (the QR import does this for you).
- XML: `<String><Key>otp</Key><Value>otpauth://totp/Issuer:user?secret=…&amp;issuer=…&amp;period=30&amp;digits=6</Value></String>`
  (`&` must be `&amp;` in XML).

```sh
kp otp work/github            # 6-digit code, current 30 s window
kp get work/github otp        # the otpauth URL itself
```

The code changes every 30 s; never store or log a generated code.

## 6. Bulk import from a config file or another vault

`import` creates a new database, so the safe shape is: build a throwaway vault,
diff it against the real one, then merge.

```sh
# 1. XML: Root > root > GROUP > entries  (the extra wrapper matters)
#    write it to a tmpfs path at 0600 and delete it afterwards
head -c 32 /dev/urandom > /tmp/kp/tmp.key && chmod 600 /tmp/kp/tmp.key
keepassxc-cli import -q --set-key-file /tmp/kp/tmp.key add.xml /tmp/kp/add.kdbx

# 2. dry run: exactly what would change
keepassxc-cli merge -d -k "$KP_KEY" --no-password-from "$KP_DB" /tmp/kp/add.kdbx

# 3. backup, merge, verify counts and one hash per value
kp backup
keepassxc-cli merge -k "$KP_KEY" --no-password-from "$KP_DB" /tmp/kp/add.kdbx
kp verify GROUP/ENTRY password
```

`merge` resolves conflicts by last modified time and only warns about history
conflicts, so read the dry-run output every time.

## 7. Backup and restore

```sh
kp backup                       # ~/.local/state/keepass-backups/<name>-<ts>.kdbx
kp backup /media/usb/kp         # off-disk copy
```

A backup is only a backup if it is **both** files. The key file must live
somewhere else (a USB stick, a printed copy, a second vault) — a copy of the
`.kdbx` alone cannot be opened without it, and a copy of both in the same folder
is no protection against theft of that folder.

Restore: copy the `.kdbx` back (0600) and open it with the key file. Keep the
broken copy until the restore is verified; `db-info` on the restored file is the
cheapest check.

## 8. Lost key file, forgotten password

There is no recovery. The KDBX is encrypted with the credentials, and KeePassXC
has no back door.

- Key file lost, password known: the vault is still unreadable without the key
  file. Restore both files from a backup, or accept the loss.
- Password forgotten, key file known: same.
- Both lost: rebuild from whatever is outside the vault (provider consoles,
  docs), and start the habit from §7.

Keep an unencrypted "break-glass" note of *where* the backups are (never the
credentials themselves) somewhere physically separate.

## 9. Sync conflicts

A cloud folder (Nutstore on this host) can produce files such as
`keepass2 (conflicted copy 2026-12-07).kdbx`. Never delete either side.

```sh
cp keepass2.kdbx /tmp/kp/main.kdbx
cp "keepass2 (conflicted copy …).kdbx" /tmp/kp/side.kdbx
keepassxc-cli merge -d -k "$KP_KEY" --no-password-from /tmp/kp/main.kdbx /tmp/kp/side.kdbx
keepassxc-cli merge -k "$KP_KEY" --no-password-from /tmp/kp/main.kdbx /tmp/kp/side.kdbx
kp backup
```

Merging re-adds entries by UUID, so the same entry edited on two devices becomes
one entry with the newer timestamp. A history conflict prints a warning and may
lose intermediate edits.

## 10. Move the key file out of a synced folder (planned on this host, E-11)

1. Close KeepassXC on every device.
2. Copy the key file to a non-synced path (`~/.config/keepass/keepassxc.keyx`,
   0600) and keep the original until step 5.
3. On this host point `KP_KEY` at the new path (and the GUI at it).
4. On the phone, import the key file from wherever you moved it to.
5. Open the vault on each device; only then delete the copy inside the sync
   folder.

Do this only when the owner asks — it changes how every device unlocks.

## 11. Upgrade KDBX 3.1 → 4.1

Not available from the CLI. In the GUI: open the vault → Database → Database
settings → Compatibility → pick KDBX 4 → save. Back up first, and make sure every
client (Android KeePassDX, KeePassXC on the phone) supports 4.1 before saving.

## 12. More than one vault

Keep work and personal in separate files, and select with the environment:

```sh
KP_DB=~/vaults/work.kdbx  KP_KEY=~/.config/keepass/work.keyx  kp ls
KP_DB=~/vaults/home.kdbx  KP_KEY=~/.config/keepass/home.keyx  kp get mail/account
```

Never mix two vaults in one command; `merge` is the only operation that touches
two at once.

## 13. Periodic hygiene

```sh
kp info                                   # KDF still Argon2? counts sensible?
kp backup                                 # one copy per change, plus weekly
keepassxc-cli analyze -q --hibp ~/hibp.txt "$KP_DB"   # needs a breach dump
keepassxc-cli diceware -W 6               # passphrases for humans
keepassxc-cli estimate 'the passphrase'   # entropy of an existing one
```

Turn on the GUI's "recycle bin" (already on in this vault) so `rm` is undoable.

## 14. Scripting notes

- Unlock once per command; there is no daemon. A loop that calls `kp` 100 times
  decrypts the vault 100 times — read what you need once into a variable.
- Keep the master password out of `argv` and `ps`: set `KP_PW_FILE` to a 0600
  file, or use a key file, never `keepassxc-cli … password` on the command line.
- `KP_PW_FILE` holds the password in plaintext; its protection is its mode. If
  that is not acceptable, do not automate the unlock — prompt for it.
- A systemd unit can pass the password through `LoadCredential=`, but a
  user-scoped `LoadCredentialEncrypted=` cannot use the TPM (verified on
  systemd 259: `Selected key not available in --uid= scoped mode, refusing.`).
