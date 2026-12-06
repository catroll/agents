# A 403 from a CSRF-protected form means "no token", not "auth broken"

## Signal

Driving a panel with curl:

```
POST /certs/markjour.com/ecc/provider   ->  HTTP/1.1 403 Forbidden
```

The identity header was set, the cookie jar was passed, the endpoint existed.
The token had been scraped from `GET /` - the dashboard, which renders no form
and therefore no `csrf` input. `token len=0`, and the panel rejected the request.

## Rule

Take the CSRF token from a page that actually renders a form (here `/certs`),
together with its cookie, and send both:

```bash
curl -s -c jar -H "Remote-User: ..." http://127.0.0.1:8796/certs -o page.html
tok=$(grep -o 'name="csrf" value="[a-f0-9]*"' page.html | head -1 | sed 's/.*value="//;s/"$//')
curl -s -b jar -c jar -H "Remote-User: ..." -H "Origin: https://<public-url>" \
  --data-urlencode "csrf=$tok" --data-urlencode 'field=value' -D hdr <endpoint>
```

Assert `token len=32/64` before posting: an empty token turns a test of the
feature into a test of the CSRF guard, and the 403 body says nothing about why.
Post with `-c jar` as well: the flash message arrives as a cookie on the 303 and
is only visible if the jar is updated.
