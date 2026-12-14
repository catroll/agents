# A build cache keyed on output text reuses artifacts after a rate or voice change

## What happened

`web/build.py` reuses an existing mp3 when the segment text and filename
match, then regenerates only the manifest. Editing `rate: -15%` in
script.md changed no text, so every segment was reused: the manifest said
`rate: -15%` while the audio was still at the old speed, and measured
duration did not move (173.3s before and after).

The manifest is the read side of the same bug: a reader that trusts
`manifest.rate` will describe audio that does not match it.

## Check

Every reuse condition must include **every input that affects the
artifact**, not just the one that is easiest to compare:

- audio: text, voice, rate, volume, pitch, and the TTS engine version;
- generated JSON: the generator version, not only the source path.

If the settings change, either put them in the artifact filename
(`seg-0001-r85.mp3`) or compare them from the previous manifest and force
a rebuild. Then run one build and assert the measured duration or file
hash changed — a settings edit that leaves the duration byte-identical is
the signal.

## Related

- `eqr-task project show W` (input fingerprinting; moved to the board) — when the *input*
  changes between runs; this one is when an *option* changes and the cache
  cannot see it.
