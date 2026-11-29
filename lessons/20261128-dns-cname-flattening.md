# A hidden CNAME looks like a missing record, not a provider feature

## Signal

During a DNS migration check, a CNAME record present in the exported zone file comes back
empty (`NODATA`) when queried at the new authoritative nameservers, while the zone file and
the old provider both had it. It is easy to report that as "the record was lost in migration".

## What is actually happening

Some providers do not serve the stored record type on the wire:

- **Root-domain CNAME flattening** — the apex cannot legally be a CNAME, so the provider
  resolves the target at query time and answers `A`/`AAAA` owned by the apex name.
- **Proxy mode (e.g. Cloudflare orange cloud)** — the provider terminates traffic and answers
  `A`/`AAAA` for the proxied hostname; the CNAME target is never exposed.

In both cases the CNAME lookup returns NODATA and the data appears under a **different type at
the same owner name**. A genuinely deleted record leaves nothing at that owner.

## How to tell them apart

Query the queried name itself for `A`, then `AAAA`:

```bash
dig +norecurse CNAME www.example.com @<authoritative-ns>
dig +norecurse A     www.example.com @<authoritative-ns>
```

- CNAME empty, A/AAAA present **with the queried name as owner** → flattened/proxied; the
  record is served, only not as a CNAME. Warn, do not fail.
- Both empty → the record really is missing.

Do not accept an `A` answer whose owner is the *CNAME target* as proof the alias exists: that
is the normal target record, reachable through the old cache or by resolving the target
directly, and it says nothing about the alias at the queried name.

## Related parser trap

`dns.zone.from_file()` rejects a zone where the apex has both a CNAME and `MX`/`TXT`
(`dns.zonefile.CNAMEAndOtherData`). Aliyun and Cloudflare both serve exactly this combination
for a flattened apex CNAME, so a strict parser refuses the file a migration check most needs;
a lenient reader with a warning is the working choice. This bit
`tools/dnsmigrate/dnsmigrate.py` on 2026-11-28 (the d3v.cn export).

## Negative result worth keeping

On d3v.cn the four "missing" CNAMEs (apex plus `auth`, `help`, `www`) were all orange-cloud
proxies; live answers were Cloudflare A/AAAA (`104.21.49.89`, `172.67.189.111`, ...). The
migration had lost nothing, and a stricter checker would have raised a false alarm.
