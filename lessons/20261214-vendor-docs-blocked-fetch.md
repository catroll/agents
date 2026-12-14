# Vendor docs are blocked from this host; retry through the local proxy

Learned 2026-12-14, fetching OpenAI and Google commerce docs for the juanshui
platform checklist.

## Symptom

```
curl https://developers.openai.com/commerce/llms-full.txt   # 403 Forbidden (Cloudflare)
web_fetch https://developers.google.com/merchant/ucp/guides/overview  # CONNECT_TIMEOUT
```

`learn.chatgpt.com` (a docs mirror) also times out from here.

## What works

From this host a local HTTP proxy solves it: `curl -x http://127.0.0.1:10809
https://developers.openai.com/commerce/llms-full.txt` returns 200 (79 KB);
`10808` also works, while `127.0.0.1:8118` (privoxy) still gets 403. There is no
`set_http_proxy` tool or shell command on this machine; pass `-x` per call.
With the proxy, `developers.openai.com` and `support.google.com` are both
readable, so use the proxy first and the mirrors second.

| Need | Working source |
| --- | --- |
| OpenAI merchant onboarding, verification, feed upload | `help.openai.com/en/articles/20001635-setting-up-your-business-on-chatgpt` |
| OpenAI business claim, agent, insights | `openai.com/business/businesses-in-chatgpt/` (curl with a browser UA works) |
| OpenAI commerce policy | `openai.com/policies/commerce-policies/` (curl with a browser UA) |
| OpenAI feed schema | `developers.openai.com/commerce/specs/file-upload/products` only via `web_search` snippets; secondary write-up `mageplaza.com/blog/chatgpt-product-feed-magento-2.html` matches the snippets |
| Google UCP guides | `developers.google.cn/merchant/ucp/...` — same content, reachable |
| Google Merchant Center policy pages | `support.google.com/merchants/...` reachable |

## Rule

When a vendor doc host answers 403 or times out, do not retry the same URL with
another tool and do not answer from memory. Try the `developers.google.cn`
mirror for Google, the `help.*` and marketing pages for OpenAI, then `web_search`
to read the blocked page's text through the index. Record which page was read
from a mirror, so a later reader can tell a primary source from a summary.

## Negative results

- `r.jina.ai` is unreachable from this host, so the reader proxy is not a fallback.
- A browser UA does not help `developers.openai.com`; it does help `openai.com`.
