# A 502 from an aggregator is usually one model channel, and a 200 without `data` is the same failure

## Symptom

`POST https://api.hualong-ai.com/v1/images/generations` with `model: gpt-image-2-official`
answered `HTTP 502` with the body `error code: 502` — no model name, no upstream detail.
The same key, endpoint and payload shape worked for `gemini-3-pro-image` and
`gpt-image-2-free` in the same minute, and `/v1/models` still listed the 502 model.

One parallel call out of six also returned `HTTP 200` whose JSON had no `data` key
(`request_id`, `task_id`, `model`, `submitted_params`, `created` only), so a naive
`payload["data"][0]` raised `KeyError: 'data'` after the images around it had succeeded.

## What it means

- The gateway lists every channel it is configured for, not every channel that is up.
  `/v1/models` is catalog data (static `created` timestamps), so it cannot be used as a
  health probe.
- A bare `502` on one model id is that upstream channel failing, not a bad request: a
  malformed `size` or missing field comes back as `400` with a message.
- A `200` with `request_id`/`task_id` but no `data` is the same upstream failure surfacing
  after the gateway already answered the HTTP status. Treat "status 200" and "usable
  payload" as two checks.

## What to do next time

1. Probe two or three sibling model ids with a one-line prompt before concluding the
   endpoint is dead; record which ids answered and which returned 5xx.
2. Fail on the payload, not the status: require a non-empty `data` list and an item with
   `b64_json` or `url`, and print the response keys when it is missing.
3. Re-issue only the request that produced nothing. A channel failure produced no image,
   so a retry is not a second creative draw.

## Verified

2026-12-10, six images for the Echo mascot: `gpt-image-2-official` → `502 error code: 502`
(twice, at `1536x1536` and `1024x1024`), `gemini-3-pro-image` and `gpt-image-2-free` → 200
with `b64_json`; one `C2` call → 200 without `data`, re-issued once and returned a
`1024x1024` PNG. Requested `1536x1536` was accepted and silently answered at
`1024x1024`, so read the saved file's size instead of trusting the request.
