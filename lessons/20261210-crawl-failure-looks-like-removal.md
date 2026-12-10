# A crawl that fails to download a page reports it as "removed"

Date: 2026-12-10

## Signal

`refresh_docs.py --platform sc` exited `2` (changes found) with a summary that
mixed real upstream edits with pages that had never been downloaded:

```text
SendCloud: 24 change(s) — 10 changed, 14 removed
  changed stats_do.md (+8/-11 lines)
  removed bounce_do.html (-558 lines)
  removed bounce_do.md (-77 lines)
  download stats: {'page_count': 14, 'errors': 7}
```

The same run logged the real reason in `logs/sc-crawl.log`:

```text
FAIL https://www.sendcloud.net/doc/email_v2/bounce_do/: [Errno 104] Connection reset by peer
FAIL https://www.sendcloud.net/doc/email_v2/webhook/: Server disconnected without sending a response.
```

## Cause

The diff is "files in the repo that the fresh download does not have". A page
whose fetch raised is simply absent from the work directory, so it lands in the
`removed` bucket next to a page the upstream site really deleted. `--write`
copies the work directory over the mirror, which would therefore **delete**
7 tracked pages because the server reset the connection — the mirror would look
"up to date" while silently losing those pages, and the report would read as a
successful sync.

## Check

Read the `download stats` line and the crawl log before writing, and compare
the counts:

```sh
grep -c '^FAIL' <workdir>/logs/sc-crawl.log
```

- `errors=0` → `removed` means removed upstream; `--write` is safe.
- `errors>0` → every `removed` entry in the same run is suspect. Copy only the
  files listed as `changed`, leave the rest, and re-crawl the failed pages.

## Fix

Apply the `changed` files, skip `removed` while any error is outstanding, and
record the failed URLs as follow-up work. A page that is part of the current
task (here `bounce_do`, `complaint_do`) needs the re-crawl before the mirror can
be called consistent — say so explicitly rather than claiming the doc sync is
complete.
