# Ingesting a third-party wordlist: unstable hashes and look-alike characters

## Trigger

`make lists` re-downloads a 3.6 MB page on every run although nothing changed
(`same URL, same byte count, different sha256`), and the built words look wrong
in two quieter ways:

- every IPA shows `ә` instead of `ə` (`/ˈkænsәl/`), and
- Chinese glosses contain a literal `\n` instead of a line break
  (`"n. 取消, 撤消\nvt. 取消"`).

## What is actually going on

1. **Some pages are not content-addressable.** The Oxford wordlist page embeds a
   per-fetch token (first differing byte at offset 1701). Two fetches of the same
   list give the same size and different sha256, so a hash check can never pass
   and every run pays for the download again.
2. **Corpora carry look-alike code points.** ECDICT writes the schwa as
   CYRILLIC SMALL LETTER SCHWA `U+04D9` in 150,662 rows and as LATIN `U+0259` in
   only 58,584; it also uses `U+02CA`/`U+02CB` for stress and `U+00A0` inside
   some entries. Rendering looks nearly right, so nothing fails loudly.
3. **Newlines are stored as the two characters `\` `n`** inside some CSV cells,
   so `str.splitlines()` does not split them and a "take the first two senses"
   rule silently returns one giant line.

## What to do

- Verify each source with the strongest check that is actually stable:
  hash content for frozen files (CSV/TSV dumps), **size only** for pages that
  carry tokens, and parse a cheap invariant for both (the Oxford page must yield
  ~5,000 headwords; a CEFR CSV must yield thousands of rows).
- Keep a manifest `{url, file, bytes, sha256, fetched}` next to the build, and
  print `N downloaded, M from cache` every run — a permanent `N=20` on an
  unchanged tree is the signal that the check is wrong, not that the source
  changed.
- Normalise text at the boundary, before it reaches the data model:
  `str.translate` a small map for script look-alikes (`ә→ə`, `ˊ→ˈ`, `ˋ→ˌ`,
  NBSP→space), and split cell text on `re.split(r"\\n|\n", text)`.
- Assert the shape after cleaning: every phonetic starts `/` and contains no
  Cyrillic; every gloss has a CJK character and no `\`; rebuild twice and diff
  the output (it should be byte-identical).

## Negative results / notes

- ECDICT's other non-ASCII phonetics (`æ ɔ ɪ ʃ ʌ ɑ ŋ ʒ ɒ θ ʊ ɜ ð ɚ ɡ`) are the
  correct IPA code points — only `ә`, `ˊ`, `ˋ`, NBSP needed mapping.
- Checking the whole corpus for `[Ѐ-ӿ]` is cheap (one pass) and catches the class
  of bug; a screenshot review would not.
- Oxford page count after correct parsing: 5,975 `<li>` → 4,957 headwords; if a
  future scrape reports fewer, suspect the regex before the site.

Related: `20261210-scrape-optional-attribute-undercount.md` (same page, the
optional-attribute trap), `20261117-doc-facts-must-be-measured.md`.
