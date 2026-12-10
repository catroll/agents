# A vendor doc page curls down to its navigation — try `/llms.txt` and `.md` before concluding the page is empty

## Trigger

`curl` of an official documentation page returns 10–15 KB of sidebar and footer with none of the article: e.g. `pay.weixin.qq.com/doc/v3/merchant/...`, `opendocs.alipay.com/open/...`, `docs.<vendor>.com/...`, or the law database `flk.npc.gov.cn/detail?...` (9 bytes of SPA shell). Re-fetching, changing UA, or rendering headless costs minutes and often still yields nothing.

## What happened (2026-12-09)

While collecting first-party material for `docs/ec/`, four different sites behaved this way in one session:

- **Alipay `opendocs.alipay.com`**: `/open/...` pages returned 15 bytes of `<script>` shell. The site publishes machine-readable indexes — `https://opendocs.alipay.com/llms.txt` lists every doc section, and **appending `.md` to a doc URL returns the Markdown source** (`https://opendocs.alipay.com/open/00dn78.md` gave the full async-notification page, retry schedule included).
- **Medusa / Saleor docs**: both print an "LLM copy" hint at the top; `https://docs.saleor.io/llms.txt` (370 KB) lists every page, and `.md` suffixes resolve.
- **WeChat Pay `pay.weixin.qq.com`**: no `.md`, but the JSON payload behind the SPA is embedded in the HTML — extracting `href="/doc/v3/merchant/<id>"` gave the exact child-page IDs, and those pages fetched fine as text.
- **`flk.npc.gov.cn`** (National Laws Database): SPA; `api/detail` also returns the shell. The text was available from official republications instead — `npc.gov.cn` news pages, `gov.cn/zhengce/...`, and ministry sites — flagged as "authoritative second-hand".

## The check that catches it next time

1. **Try the machine-readable index first**: `<site-root>/llms.txt`, then `<doc-url>.md`. A successful fetch is usually 10× the size of the shell and starts with a heading, not `<script>`.
2. **Measure before believing**: a "page" under ~1 KB of visible text is a shell; dump `wc -c` and look for a heading within the first 40 lines.
3. **If it is a SPA, find the JSON or the child-ID list inside the HTML** (`grep -o 'href="/doc/...'`), then fetch those leaf pages — that is how the WeChat Pay API list was recovered.
4. **For law/regulation text, prefer official republications over fighting the SPA**: 全国人大网新闻页, 中国政府网政策文件库, 部委网站转载, 国务院公报. Record the mirror and label it "权威二手" — do not cite the SPA URL as if it were read.
5. **Anti-bot 412 is a stop sign, not a retry loop**: `customs.gov.cn` returns 412 (瑞数 JS challenge) to plain curl and to headless Chromium (0-byte DOM after a 60 s wait). Use `gov.cn/zhengce/zhengceku/...` reprints of the same 海关总署公告; do not spend another 20 minutes on the origin site.

Negative result worth keeping: Googlebot UA sometimes returns server-rendered HTML from Alipay, but this is unreliable across products — the `.md` endpoint worked for every page tried, so prefer it.

## Files

- `docs/ec/12-payments-cn.md`, `docs/ec/13-compliance-cn.md` (sources fetched this way)
