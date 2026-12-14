# A JSON-mode LLM call fails with "did not contain valid JSON" while `output_tokens` equals `max_tokens`

**Signal.** An OpenAI-compatible structured-output call (meeting minutes on
`deepseek-flash`) failed with `ValueError: model response did not contain valid
JSON: '{"summary":…'`, and the usage ledger for the same calls showed
`output_tokens` of 4096, 3709, 4096 against `reasoning_tokens` of 3624, 2641,
3261 — the ones that failed sat exactly on the 4096 `max_tokens` cap.

**Cause.** The request sent no thinking switch, so the supplier's default
(thinking on) applied. Reasoning tokens are billed and counted inside
`max_tokens`, so a short prompt left almost no room for the JSON. The parser was
the first thing to notice and its message blamed the content, not the budget.

**Fix.** State the mode explicitly for structured-output capabilities
(`thinking: {"type": "disabled"}` on DeepSeek), and carry the provider's
`finish_reason` so a `length` answer becomes "hit the output limit" instead of
"malformed JSON". In Winnie this is `FeatureSpec.thinking=False` plus
`ChatResult.finish_reason`; note `complete()` drops the finish reason, so the
caller must use `chat()`.

**Generalisable.** Before debugging a parse error from an LLM, read the token
split: `output_tokens == max_tokens` means truncation, and `reasoning_tokens`
says whether hidden reasoning ate the budget. Any call whose answer must parse
should either disable reasoning or budget for it, and its error path should tell
"cut off" apart from "malformed".

Project record: `~/Projects/Mine/winnie/docs/lessons/20261214-json-parse-error-is-a-token-limit.md`.
