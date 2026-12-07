# Fact-checking a secret must never print the matching line

**Signal.** Verifying "is this credential readable?" I printed the matching
row/line to show the evidence. That put a live 42-byte GitHub PAT and later a
whole DKIM RSA private key into the tool output and the session transcript —
the key was stored as one cell of a Markdown table, so `ln.strip()` returned
the entire PEM block.

**Rule.** Never emit a line, cell, JSON field or search snippet from a document
that may contain a secret, not even truncated "for context". Prove readability
programmatically instead:

```python
# does the server return the secret? compare hashes, print a boolean
src = pathlib.Path(f).read_text(encoding="utf-8-sig").strip()
returned = response_json["text"].strip()
print("equals_file:", hashlib.sha256(returned.encode()).hexdigest()
      == hashlib.sha256(src.encode()).hexdigest())
print("chars:", len(returned), "prefix:", returned[:3] + "***")
```

For regex triage, print the pattern name, the file, and a count — never
`m.group(0)`. If the match itself must be shown, show only `m.group(0)[:4] +
"…"` and the length.

**Why the usual "first 80 chars" guard fails.** A Markdown table row or a
one-line JSON field can hold an entire PEM key; any prefix/suffix slice of that
line still leaks most of it. Line-based redaction assumes the secret is on its
own line, which is exactly false in tables, JSON dumps and chat logs.

**A leak is not ephemeral.** The transcript is persisted in the session log
(`~/.dsh/sessions/...`), so a printed secret now has a second home outside the
indexed file. Treat printed credentials as compromised: rotate them, then fix
the query.

**Negative result worth keeping.** `grep`/`sed`/`head` on "the line containing
the token" is the same trap; use `grep -c` or `python` with the comparison
above. The same check applies before printing a search-hit snippet, a diff, or
a database row.

## A redaction regex written for one syntax leaks every other syntax

**Signal.** Asked "which config files hold credentials?", I grepped the files
and ran the output through `sed -E 's/(:\s*").*(")/\1<REDACTED>\2/'`. It matched
`key: "value"`. The YAML in question used `key: value` — no quotes — so the
whole live value printed (Aliyun AccessKey + secret, Cloudflare token) into the
tool output and the session transcript.

**Rule.** Two failures in one line: quoting the file at all, and writing a
redaction rule for the syntax you assumed rather than the syntax on disk. Print
**key names only** — `grep -oE '^[[:space:]]*[A-Za-z0-9_.-]+:'` — and get the
*count* of value-shaped lines separately, never the values.

**Verify the redaction, do not trust it.** After any redaction, assert the
output holds no candidate value, e.g. compare the set of secret-looking tokens
in the output against the ones in the input:

```bash
# tokens present in the file but absent from the (redacted) output
comm -13 <(grep -oE '[A-Za-z0-9_+/=-]{24,}' /tmp/out | sort -u) \
         <(grep -oE '[A-Za-z0-9_+/=-]{24,}' "$f" | sort -u) | wc -l
```

A non-empty result means the output still contains values the file had. Run it
before showing the output, not after. Unquoted YAML, `.env` (`KEY=value`),
JSON (`"key": "value"`) and TOML (`key = "value"`) all need different rules;
only a key-name-only query is syntax-independent.