# BillionTok (billiontok) — TODO

> Project: /home/catroll/Projects/Mine/billiontok
> Prefix: BT
> Next ID: BT-006
> Updated: 2026-12-01

### Batch B20261201-upstream-quiet — upstream request footprint (2026-12-01, done)

- [x] **BT-006** [P1][B20261201-upstream-quiet] Cut the upstream request footprint: 600s interval, jitter, neutral UA, merged reconcile -> done 2026-12-01
  - Why: every PAT request is one permanent line in the upstream NewAPI audit trail (`/api/audit/self`, no switch, no retention); a fixed ticker also pinned every sync to the same second of the minute (`:11` in 202 of 300 sampled rows).
  - Done when: default `sync_seconds` is 600, each pass is jittered, no custom `billiontok/0.1` UA is sent, sync and reconcile share one timer, and the first sync waits one interval.
  - Ev: `go test ./...` and `make check` pass; tests `TestSyncSecondsDefaultsToTenMinutes`, `TestSyncJitterPercentBounds`, `TestNextDelaySpreadStaysWithinBound`, `TestClientUserAgent`; end-to-end with a recording proxy on 8798: 4 upstream calls, UA `Go-http-client/1.1`, gaps 19.0s/0.1s at a 20s test interval (production 600 ±10%).

## Theme: plan sales and the recorded top-up mode

Plans sell a total-token cap only; unit prices live in `model_prices` and are
used just to reserve upstream quota. The price ratio is not part of a plan and
is reserved for a recharge-card / token-pack mode that adds the purchased amount
to an existing Key; that mode is recorded, not implemented.

### Batch B20261201-plans — plan pricing and model list prices (2026-12-01, open)

- [x] **BT-001** [P1][B20261201-plans] Replace the 27 discounted live plans with nine 1.00x tiers -> done 2026-12-01 (live DB: 9 plans, all `price_ratio_bp=10000`; old DB backed up; form/seed/tests/docs updated; `make check` pass; commit `a49d942`, not pushed)
  - Done when: every plan row in the live DB has `price_ratio_bp=10000`, one row per total-token tier, and the admin form can no longer submit a discount.
  - Ev: `sqlite3 data/billiontok-live.db "select id,name,total_tokens,price_ratio_bp from plans order by id"` (9 rows, one ratio), backup `data/billiontok-live.db.bak-20261201-084040`, commit `a49d942`
- [ ] **BT-002** [P2][B20261201-plans] Recharge-card / token-pack top-up mode (recorded only)
  - Done when: buying a card or token pack adds the amount to the buyer's current Key instead of creating a new Key, and `price_ratio_bp` governs face value to credited quota; not scheduled.
  - Ev: requirements 9.1; no code yet.
- [x] **BT-003** [P1][B20261201-plans] Move plan unit prices to a model list-price table -> done 2026-12-01 (plans keep total tokens only; `model_prices` peak/off-peak USD per 1M; startup backfill; `make check` pass; commit `56e9d7f`, not pushed)
  - Done when: plans no longer store or expose unit prices; a separate model table maintains peak/off-peak list prices; plan quota is reserved from the peak price; live DB and UI reflect it.
  - Ev: `sqlite3 data/billiontok-live.db "select id,total_tokens,quota from plans order by id"` (10M -> 40M), `model_prices` 2 DeepSeek rows, `/admin/models` 200, commit `56e9d7f`
- [x] **BT-004** [P1][B20261201-plans] Remove the upstream quota budget from plans -> done 2026-12-01 (plan schema/API/UI no quota; quota computed per key at issue; all legacy plan price columns dropped; live DB/UI verified; `make check` pass; commit `e1c5a96`, not pushed)
  - Done when: a plan stores and exposes only its total-token cap, and the upstream quota budget is computed when a key is issued.
  - Ev: `sqlite3 data/billiontok-live.db "pragma table_info(plans)"` has no `quota`; `/admin/plans` headers are 套餐/总 Token/有效期/状态; `make check` pass.

### Batch B20261201-upstream-models — upstream model inventory (2026-12-01, done)

- [x] **BT-005** [P2][B20261201-upstream-models] Fetch, persist and periodically sync each upstream's model list -> done 2026-12-01 (new `upstream_models` table + `models_synced_at`/`models_sync_error`; `GET /api/user/models` via `Adapter.ListModels`; per-account 模型清单 page with select-all, default enabled, save; hourly background sync configurable by `upstream.model_sync_seconds`; vanished models kept, greyed and struck through with 上游已下架 badge; `make check` and `go test -race ./internal/...` pass; live fetch of 54 models verified)
  - Done when: the upstream account list can fetch the available model list, the checked set persists across restarts and periodic syncs, all models start checked, and a model missing upstream is shown greyed with a strikethrough while keeping its checked state.
  - Ev: `go test ./internal/server -run TestAdminUpstreamModelInventory`, live run log `/tmp/billiontok-model-verify/server.log` (`models:54`), `sqlite3 /tmp/billiontok-model-verify/verify.db "select count(*),sum(enabled) from upstream_models"` -> `54|3`; docs in design 3.2/5.8, operations 6, requirements 5.2.
