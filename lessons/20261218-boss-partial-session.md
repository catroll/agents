# BOSS Zhipin: profile success is not a full session check

Date: 2026-12-18

## Signal

`/wapi/zpuser/wap/getUserInfo.json`, `/wapi/zprelation/friend/getGeekFriendList.json`
and `/wapi/zprelation/interaction/geekGetJob` returned `code=0`, while
`/wapi/zpgeek/search/joblist.json` and `/wapi/zpgeek/job/detail.json` returned
HTTP 200 with:

```json
{"code":37,"message":"您的环境存在异常."}
```

`kabi-boss-cli` raises `SessionExpiredError` with the text `环境异常
(__zp_stoken__ 已过期)`. The same Edge profile had 18 `zhipin.com` cookies,
including `wt2`, `wbg`, `zp_at` and `__zp_stoken__`.

## Why it matters

A profile endpoint succeeding does not prove the endpoint you need is usable.
`__zp_stoken__` can be stale or rejected for search/detail while profile, chat
and recommend still work. Treating `get_user_info` success as full readiness
makes a CLI report "authenticated" and then fail on its main action.

## Check and fix

- Verify the endpoint you are about to use, not only `getUserInfo.json`.
- In `tools/resume/boss-zhipin`, `boss-demo status --deep` checks search and
  recommend and reports `ready=false` with `environment_risk` while the profile
  still succeeds.
- Refresh the BOSS login in the selected browser profile and retry. Do not loop
  or retry `code=37`.
- The upstream message says `boss logout && boss login`; that refers to its own
  saved credential. For a browser-cookie CLI, re-login in the browser profile.

## Evidence (2026-12-18)

- `tools/resume/boss-zhipin` commit `d400a9d24`.
- `boss-demo doctor` reported ready; `status`, `me`, `chat` and `recommend`
  succeeded; `search golang --city 北京` and `detail <securityId>` both exited 1
  with `code=37`.
- `make check` passed 17 tests; the failure is an upstream session/risk
  condition, not a parser bug.
