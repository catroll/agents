# A diagnostic request against a write endpoint with dummy data writes production

Trigger: debugging a form endpoint with `curl -d 'provider=…&token=x'`, or any
probe that hits a handler which persists state, "just to see the status code".

## What happened

While diagnosing a 403 on `POST /settings/token` (info-panel, 2026-12-06) I
probed several header combinations against the **running service**:

```sh
curl -X POST -H 'Host: info.eqr.hosts.d3v.cn' -H 'Remote-User: catroll' \
     -H 'Origin: https://info.eqr.hosts.d3v.cn' \
     --data 'provider=hualong&token=x' http://127.0.0.1:8794/settings/token
```

The probe printed `303`, which I read as "the header set was accepted" and moved
on. It was also a successful save: the real relay token in
`~/.config/info-panel/info-panel.env` was replaced by the single character `x`.
The panel kept working for the other provider, so nothing else failed; the loss
was only found 20 minutes later when the token length was checked.

## The rule

- A probe must not carry a *valid* request into a handler that writes. For a
  write endpoint, either:
  - point the process at a scratch state file (`-config` with another
    `credentials.file` / data dir, a test instance on another port), or
  - send a request that cannot pass validation (no identity header, wrong
    origin) and read the rejection.
- Read the *effect*, not the status: after any probe that might have written,
  diff the state (`sha256sum`, `git status`, the file's mode/mtime). A 303 from
  a save form means "wrote and redirected", not "validated".
- Keep the previous value before testing: copy the file aside
  (`cp -p … …/backup`) so a mistake is one `cp` away from fixed.
- When a credential is involved, print lengths and masks, never values.

## Evidence

`POST /settings/token` with `token=x` returned 303 and rewrote
`~/.config/info-panel/info-panel.env`; the token length went 383 → 1 and was
restored from the conversation's original value. The same class of probe with a
wrong `Origin` returns 403 before any write, which is the safe form.

## Related

- `20261205-scripted-replace-silent-noop.md` — same turn family: an action that
  looks successful while the effect is different from the intent.
