# A punctuation sweep can delete prose, not just characters

Trigger: after running a mechanical ASCII/typo cleanup over Markdown or HTML,
`git diff` shows a sentence that is not just re-punctuated: text is missing next
to the change.

A script replaced `§7` with `section` plus a later pass replaced the same anchor
string region, and a documentation paragraph that started with
`**Logs.** The acme.sh log page supports tail` lost its opening sentence
(`instead and needs no unit.` was left followed by a bare ` (100-5000 lines)`) -
while every test still passed, because nothing tests prose.

Punctuation replacement itself is safe; the damage came from reusing a text
anchor that a *previous* edit had already modified, so the replacement removed
more than the character.

Check after every mechanical sweep of prose (not just code):

1. `git diff -U1` and read every hunk - a character-only change should show one
   changed character, not a changed line with fewer words.
2. Count non-ASCII before and after and compare with the number of replacements
   you expected; an unexpected count means the pattern matched somewhere else.
3. Grep the edited file for the section headings / list markers you know it must
   contain (`grep -c '^\*\*Logs\.\*\*'`, `grep -c '^## '`), and for leftovers such
   as a bare ` (100-5000 lines)` starting with a space or `section7` without a
   space.
4. For docs, open the rendered page or check links after the sweep.

Prefer one character class at a time (`—` only, then `…` only) with the exact
replacement written down, and re-read the surrounding paragraph after each,
rather than a single dictionary pass over many files.
