# `result: null` from an unauthenticated call is not "the object does not exist"

## Signal

Checking which zones a provider hosts, without credentials:

```bash
curl -s 'https://api.cloudflare.com/client/v4/zones?name=d3v.cn'
# {"success":false,"errors":[{"code":9106,"message":"Missing X-Auth-Email header"},
#  {"code":9107,"message":"Missing X-Auth-Key header"}],"messages":[],"result":null}
```

A one-liner that prints `result[0]["id"]` shows `-` for **every** zone, which
reads as "this zone is not on Cloudflare" - the opposite of the truth here:
`d3v.cn` had already been migrated.

## Rule

Branch on `success` before reading `result`. `success:false` means the request
was rejected (missing header, bad token, wrong URI); it carries no information
about the object. Every "absence" conclusion needs a successful call that
returned an empty list, or a DNS check that does not depend on the provider.

## Network facts on this host (2026-12-06)

- `dig @1.1.1.1` times out; `curl https://dns.google/resolve` times out on
  443. Do not read either as "DNS is broken".
- `223.5.5.5`, `119.29.29.29` answered; `8.8.8.8` answered once then timed out.
- Reliable: the system resolver (`dig <name> <type>`), `223.5.5.5`, and the
  provider's HTTPS API.

Cross-check zone ownership with NS records through the system resolver
(`dig +short NS <zone>`) rather than with an anonymous provider API call.
