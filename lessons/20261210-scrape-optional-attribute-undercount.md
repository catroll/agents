# Scraping a list page: a regex that requires every attribute silently drops the rows that lack one

## Trigger

Parsing a word list / directory page with one regex over a fixed attribute order, e.g.

```python
re.findall(r'<li data-hw="([^"]+)" data-ox3000="([^"]*)" data-ox5000="([^"]*)">', html)
```

Result looked plausible (3,812 rows, A1–B2, no gaps, no parse error) but was 40% short: 2,981 unique headwords instead of 4,957, and **zero C1 words** although the page is "Oxford 3000 and 5000".

## Why

Entries that exist only in the second list omit the first attribute entirely:

```html
<li data-hw="copyright" data-ox5000="c1">      <!-- no data-ox3000 -->
<li data-hw="cancel" data-ox3000="b2" data-ox5000="b2">
```

The regex required all three attributes in that order, so every C1-only row failed to match — silently. No exception, no short file, just a smaller list that still looks complete because the remainder is alphabetically continuous.

## What to do

1. Match the **key** attribute only, then pull optional attributes out of the captured remainder:

   ```python
   for word, attrs in re.findall(r'<li data-hw="([^"]+)"([^>]*)>', html):
       a3 = re.search(r'data-ox3000="([^"]*)"', attrs)
       a5 = re.search(r'data-ox5000="([^"]*)"', attrs)
   ```

2. **Validate the count against a number the source itself states.** "Oxford 3000 and 5000" implies ~5,000 headwords; 2,981 should have been a red flag. A page that claims N items and yields 0.6 N is an under-match, not a short list.
3. Print a per-key distribution (levels, buckets, first letters) before using the data. A `Counter` of levels with **no top level at all** is the cheapest detector for this class of bug.
4. Keep the raw HTML next to the extraction script so a re-parse is one command, not a re-download.

## Negative results / notes

- `curl` of the same page with `?list=ox5000` and `?list=ox3000` returns byte-similar HTML: the filter is client-side, so there is no second URL to fetch for the 5000 list — parsing the one page properly is the only path.
- The page is server-rendered (no JS needed); the count difference was purely the regex.
- Corrected figures on 2026-12-10: 5,975 `<li>` rows → 4,957 unique headwords; A1 821 / A2 791 / B1 727 / B2 1,323 / C1 1,295; 2,163 rows carry only `data-ox5000`.

Related: `20261117-doc-facts-must-be-measured.md` (do not put eyeballed counts in documents), `eqr-task project show ST` (a regex over markup that cut rows short; that lesson now lives on the board).
