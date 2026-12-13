# An ACME DNS key is not necessarily a DNS writer

**Signal.** Adding a record through the Alidns API with the credentials from
`~/.acme.sh/account.conf` returns HTTP 400 and one of:

```
{"Code":"InvalidAccessKeyId.AccessPolicyDenied", ...}
{"Code":"InvalidAccessKeyId.Inactive", ...}
```

The two are different and neither means "wrong secret":

- `Inactive` — the key exists but is disabled (the 2026-11-05 ddns-go incident:
  a rotation disabled the key that published the AAAA record).
- `AccessPolicyDenied` — the key is valid, but its RAM policy does not allow
  `alidns:DescribeDomainRecords` / `AddDomainRecord`. ACME keys are often
  scoped to exactly the DNS-01 actions, and a policy can still allow
  `_acme-challenge` TXT while denying a sibling record.

**Check before planning automation.** Run one read-only call first, e.g.
`DescribeDomainRecords` with `DomainName` and `RRKeyWord`; do not start with
`AddDomainRecord`. A 400 with a JSON body is the API answering, so the signing
code is fine — read `Code` before touching the signing code or the console.

**What to do.**

- `Inactive`: rotate or re-enable the key in RAM, then update every consumer
  (acme.sh, ddns-go) — one step at a time, per the credential rule.
- `AccessPolicyDenied`: create a dedicated RAM user with `AliyunDNSFullAccess`
  (or the narrow equivalent) for record management; do not widen the ACME key.
- Either way, a missing DNS record is not a reason to stop: hand the exact
  record to the owner for the console and continue with the parts that do not
  need it.

The machine-level lesson from 2026-12-12: the home `acme.sh` key returned
`AccessPolicyDenied` and the relay's key returned `Inactive`, so neither could
add `winnie.markjour.com`; the record had to be handed to the console.
