# Failing paths must explain themselves and leak nothing

2026-11-30, SC #7313 abort-path verification on sctest.

## Signal

- The failed case report carried `summary.error: ""` and `steps 0/0, assertions 0/0`, so the run detail could not say why setup aborted.
- The same case log contained the full `apiKey` value in two places: `httpx:_send_single_request` logs `HTTP Request: POST <full URL>` at INFO, and `request_executor.execute#385` repeats the URL.

## Checks

- **A report field that is only read is not a field.** `main.py::_normalize_result` and the run banner read `summary["error"]`, but `execute_dsl` built the summary without it, so every failure rendered an empty reason. Grep the producer before trusting a field; run one failing case and assert the rendered reason is non-empty, not merely that `success == false`.
- **Redact at the logging handler, not at the call site.** The request builder masked `Params`, yet the HTTP client logged the raw URL. Attach one filter to every handler that can emit (run log + per-case log); it rewrites the record before formatting so third-party loggers are covered too.
- **Verify with the value, not the intent:** `grep -c 'apiKey=[0-9A-Za-z]' <case.log>` must be 0 after the run, and the redacted form must still show which parameter it was (`apiKey=***`).

## Where the fix lives

- `woody/services/coder/utils/secret_redaction.py` — `redact_secrets` + `SecretRedactionFilter` (query and JSON forms).
- `woody/services/coder/main.py` — filter on `_run_log_handler` and `CaseLogHandler`; `execute_dsl` now puts failed-step errors into `summary.error` and prints the reason under the failed banner.
- `woody/services/coder/engine/dsl/executor/step_executor.py` — a repeat that never reaches `min` appends the last `statusCode`/`message`.
- Tests: `tests/test_secret_redaction.py`, `tests/test_repeat_foreach.py`.
