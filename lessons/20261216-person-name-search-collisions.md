# A person's name in the owner's own corpus is not unique — verify the standalone mention and key on names only

Date: 2026-12-16

## Signal

Building a per-person digest by searching the local document index
(`winnie-index`, `POST http://127.0.0.1:8790/search`), several contacts get
excerpts about somebody else:

- `刘志` gets a paragraph about `刘志纯` (a 1931 gold case): the two characters
  are the first two of a longer name.
- `何娜` gets a colleague's career because both cards name the same company.
- A summary repeats the card's company and tag UUIDs as if a document had said
  them.

The search itself is not wrong: it is a phrase match over overlapping CJK
bigrams and it returned the chunks it was asked for.

## Cause

1. CJK tokenization is bigrams, so a two-character name matches inside any
   longer run containing those characters (`刘志` inside `刘志纯`), and the
   substring term check cannot separate them.
2. Keys that are not the person's own name (phone, email, company) find records
   that merely share the attribute — a shared or wrongly stored number in a
   contact-sync log, or a colleague's profile at the same employer.
3. Any card field passed to the summariser returns in its answer as if the
   documents had stated it, opaque ids included (the `tags` values are UUIDs).

## Fix

- Search keys are the person's own names only: the display label, the
  structured name in both orders, the nickname, and the parts of an
  `org，branch，person` label. Generic parts (银行/支行/公司/…) are skipped.
- Verify each hit in the fetched text: the name must occur as a standalone
  mention. For a two-character CJK name the **following** character decides —
  a name character (`纯`, `云`) means a longer name, drop the hit; a function
  word (`的`, `与`), punctuation, space or digit means a real mention.
- Send only excerpts to the model; no card fields.
- Treat the model's `NO_RELEVANT_INFO` (or an equivalent Chinese phrase) as
  "write nothing".

## Negative results (do not repeat)

- Requiring both neighbours to be non-CJK rejects real mentions in running
  prose (`马波与汤迎锋互为配偶`, `和马波说`): `马波` vanished from every digest.
- Letting the preceding character rescue a match accepts `…梁壁纯与刘志纯…`
  (`与` is a function word, `纯` is not); keep the following character in charge.
- Identifier keys were pure noise: of 707 contacts, zero candidates came from an
  email/phone key alone, while one contact was attached to a stranger's log line
  through a shared number.
- Company keys cost recall for no precision: dropping them removed 29
  candidates and inspection showed those were colleagues' documents.

## Side effect worth knowing

`GET /doc` re-checks the text against the index's credential policy; a file
whose text matches `sk-…`, `-----BEGIN … PRIVATE KEY-----` or a like shape is
**sealed** and becomes unsearchable afterwards. A per-person read pass therefore
changes what the index can find later — that is the index's fail-closed design
(`sensitive.allow` is the escape hatch), not a caller bug. Report it instead of
hunting for a lost document.

Working implementation and its precision guards:
`~/Projects/Mine/contact/scripts/local-knowledge-notes.py`.
