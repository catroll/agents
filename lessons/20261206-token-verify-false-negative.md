# `/user/tokens/verify` rejects a working account-owned token

## Signal

```bash
curl -s https://api.cloudflare.com/client/v4/user/tokens/verify \
  -H "Authorization: Bearer $CF_Token"
# {"success":false,"errors":[{"code":1000,"message":"Invalid API Token"}]}
```

The same token then answers normally on the endpoint that matters:

```bash
curl -s "https://api.cloudflare.com/client/v4/zones?name=d3v.cn" \
  -H "Authorization: Bearer $CF_Token"
# {"success":true,"result":[{"name":"d3v.cn","status":"active",...}]}
```

`/user/tokens/verify` only accepts **user-owned** tokens. Account-owned or
scoped tokens fail it with `1000:Invalid API Token` while every zone and DNS
call they are allowed to make succeeds.

## Rule

Gate a credential on the call production will make (`GET /zones?name=<zone>`,
then a read of `/zones/<id>/dns_records`), not on a generic "verify" endpoint.
A failed verify is a statement about the endpoint, not about the token.

## Second half of the same mistake

The first report of "the stored `dns_cf` credential cannot authenticate" came
from reading the YAML key name and value length, not from a live call — and the
file had already been rewritten (`CF_Key` -> `CF_Token`, `stat` mtime 4 minutes
after the read) before the conclusion was published. Re-read the file and make
one authenticated read-only call before calling a credential broken; quote the
mtime of what was inspected.
