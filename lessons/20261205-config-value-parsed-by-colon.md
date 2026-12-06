# Parsing `key: value` with awk's colon separator truncates values with a colon

Trigger: an installer reads a port/hostname from a YAML-style config and the
health check passes against the wrong port; `listen: 127.0.0.1:8796` becomes
`127.0.0.1`.

```sh
# wrong: field 2 is everything up to the next colon
LISTEN=$(awk -F': *' '/^listen:/ { print $2; exit }' config.yaml)
# 127.0.0.1
```

Then `curl -fsS "http://$LISTEN/healthz"` silently "succeeded" because the host
had something on port 80 and `curl -f` only fails on 4xx/5xx, so a `301` to
HTTPS counted as healthy. The service was fine; the check was meaningless.

Fix both ends:

```sh
LISTEN=$(sed -n 's/^listen:[[:space:]]*//p' config.yaml | head -n1 | tr -d '"'\'')
```

- Strip the key prefix instead of splitting on the separator; values are allowed
  to contain colons (addresses, URLs, times).
- Make the health check assert identity, not just exit status:
  `curl -fsS "http://$LISTEN/healthz"` and then check the JSON (`grep -q '"status":"ok"'`)
  or compare against the expected port. For HTTP/2 and redirects, `-f` is not a
  liveness check.
- Test the parser with a value containing a colon (`127.0.0.1:8796`,
  `https://...`), not only a simple word.

Evidence (2026-12-05, acme-webui installer): the printed health URL was
`http://127.0.0.1/healthz` and reported ok, while the real service listened on
8796. After the sed fix the log showed `health: ok (http://127.0.0.1:8796/healthz)`
and a 404/301 on the wrong endpoint would now fail because the check is tied to
the parsed address.
