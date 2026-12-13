# A cleanup command that reports "found N" and then "removed 0" is two different sets

Trigger: a detector's output sits directly above a mutator's no-op report —
`检测到的不可见字符: U+00A0: 9` followed by `实际删除: 未发现字符` and
`删除 0 个` — or any tool where "what it sees" and "what it changes" are
written by separate code paths.

## What happened (2026-12-12, staticize `media/attach/clean_invisible.py`)

`python media/attach/clean_invisible.py media/articles/2025/07/01/es2025.md
--in-place` printed 9 × U+00A0, then "实际删除: 未发现字符", then exited 0 having
written an identical file.

The report was not wrong, it was *coherent with a hidden rule*: `scan_text()`
flags NBSP as anomalous, but `should_remove()` never removes it — the only
handling was `--replace-nbsp`, which turns it into a plain space. No flag was
given, so nothing happened, and the tool said "cleaning complete: deleted 0".

Two more defects fell out of the same code once the mutating paths were
exercised:

- `--replace-nbsp` had never been run and crashed: `replaced` was keyed by the
  raw character (`"\u00a0"`) while `print_report()` expects `"U+00A0"` and does
  `int(codepoint[2:], 16)` → `ValueError: invalid literal for int() with base
  16: ''`. A detection-only smoke test can never reach this.
- On a *clean* file the early `if not found: return` skipped the write too, so
  `cat clean.txt | script` produced empty output and `-o out.txt` created
  nothing — silent data loss on the happy path.

## The rule

- One set per pipeline stage, or say so. Compute `leftover = detected − handled`
  and print it; when the run changes nothing, name the option that would
  (`--remove-nbsp` deletes, `--replace-nbsp` substitutes). "Found 9 / deleted 0"
  without that sentence reads as a bug in the tool.
- A detection report is not a test. Every mutating flag needs a test that runs
  it and asserts the file bytes — the replace path here had a crash that no
  amount of scanning would reveal.
- Keep detection-only and mutate modes honest separately: `--check` returning 1
  is a different contract from cleaning returning 0, and the clean-input path
  must still write the output stream.
- For CJK text, `**label**<NBSP>：` should lose the space, not gain one: a normal
  space before `：` is the wrong spacing, so `--remove-nbsp` is the right
  default suggestion, not `--replace-nbsp`.

## Measured: blanket deletion is not a normalization

A site-wide `--remove-nbsp` over 53 articles (1034 lines, uncommitted) deleted
NBSP everywhere it appeared. Of the changed lines, 42 joined two words that
had been separated only by a no-break space (`CRC␠with` -> `CRCwith`,
`messages␠as spammers` -> `messagesas spammers`) and 364 were box-drawing
trees inside code fences (`│␠␠ ├──` -> `│ ├──`), which broke their alignment.
Deleting whitespace removes the separator; replacing it with a space keeps the
words apart. Never run the delete mode across a corpus without checking a diff
sample first — the gluing is invisible in a diff that only shows spaces.

## Evidence

`media/attach/clean_invisible.py` + `tests/test_clean_invisible.py` (7 tests:
pass-through on stdin and `-o`, no-op report, `--remove-nbsp`, `--replace-nbsp`,
`--check` exit codes, flag conflict). The article diff is exactly the nine
`**…**<NBSP>：` → `**…**：` removals; `markjour.utils.md.convert()` renders
`<strong>新增 Promise.try () 方法</strong>：用于…`.

While verifying, `python3 -m unittest discover -s tests` gave 36 failures the
`make test` target does not — that env trap is its own lesson
(`20261204-make-test-env-vs-raw-unittest.md`); run the documented entry point.
