# Native messaging host lookup differs in Chrome for Testing

Learned 2026-12-19 while testing the resume browser capture extension with
Playwright.

## What happened

The extension called `chrome.runtime.sendNativeMessage("com.eqr.resume", ...)`
and got:

```text
Error: Specified native messaging host not found.
```

The host manifest was installed under both `~/.config/chromium/NativeMessagingHosts`
and `~/.config/google-chrome/NativeMessagingHosts`. `strace` showed Chrome for
Testing searched:

```text
<user-data-dir>/NativeMessagingHosts/com.eqr.resume.json
/etc/opt/chrome_for_testing/native-messaging-hosts/com.eqr.resume.json
```

It never read the branded Chrome/Chromium user-config paths. Copying the manifest
into `<user-data-dir>/NativeMessagingHosts` made the call succeed.

Branded Edge with its default profile reads
`~/.config/microsoft-edge/NativeMessagingHosts/`; when Edge is launched with a
custom `--user-data-dir` (Playwright), it reads
`<user-data-dir>/NativeMessagingHosts/` first and may fall back to
`~/.config/google-chrome/NativeMessagingHosts/`. The Microsoft docs path is
correct for the installed user browser with its normal profile.

## Check

- Playwright/Chrome for Testing: create
  `<userDataDir>/NativeMessagingHosts/` and put the host manifest there before
  launch, or install under `/etc/opt/chrome_for_testing/native-messaging-hosts/`.
- Branded Edge default profile:
  `~/.config/microsoft-edge/NativeMessagingHosts/`.
- Branded Edge with a custom `--user-data-dir`: `<user-data-dir>/NativeMessagingHosts/`.
- Branded Chrome: `~/.config/google-chrome/NativeMessagingHosts/`.
- If the host is still not found, trace with
  `strace -f -e trace=openat,stat,access -o /tmp/native.log ...` and grep for
  `NativeMessagingHosts`; distinguish "host not found" from "origin forbidden".
