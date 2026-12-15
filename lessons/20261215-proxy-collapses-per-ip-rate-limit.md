# A per-IP limit tested from loopback becomes a global limit behind nginx

A `RateLimiter` keyed on `self.client_address[0]`. Direct tests passed: two
requests allowed, the third returned 429. With nginx in front, every request
arrives from `127.0.0.1`, so all clients shared one bucket. Reproduced by
sending three requests with different `X-Forwarded-For` values from the same
peer: `200, 429, 429`.

The unit test could not see this because it connected directly. The check that
catches it is a proxy-topology test: send distinct `X-Forwarded-For` values from
a loopback connection and assert independent buckets, and assert a spoofed
header from a non-loopback peer is ignored.

Rules: trust `X-Forwarded-For` only when the TCP peer is the configured proxy
(loopback in this setup), take the first untrusted hop, and set
`proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;` in the proxy
config. Record the topology in the test, not just the direct case.

Seen 2026-12-15 in juanshui: the local smoke passed 10/10 and the public
deployment did not exist yet, so the limit had never run behind the proxy.
