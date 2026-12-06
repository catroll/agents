# Money (money) — TODO

> Project: /home/catroll/Projects/Mine/WLB/money
> Prefix: MNY
> Next ID: MNY-017
> Updated: 2026-12-05

## Theme: personal ledger with a web UI

Goal: a local, single-user finance tool that tracks every account (bank cards,
credit cards, wallets, liabilities) and every expense with payer account, payee,
and category. Data lives in one SQLite file; the UI runs at `127.0.0.1:8791`
and is published behind tinyauth at `https://money.eqr.hosts.d3v.cn/`.

### Batch B20261130-finance-app — first usable version (target 2026-11-30, done)

- [x] **MNY-001** [P1][B20261130-finance-app] SQLite schema, seed data, money and balance logic -> done 2026-11-30 (19 tests pass; `money/server/test/lib.test.js`, `make check`)
  - Done when: schema v1 creates accounts/categories/transactions/budgets/settings; `node --test` covers cents parsing, balance direction (asset vs liability), month ranges.
  - Ev: `money/server/test/lib.test.js`, `make test`
- [x] **MNY-002** [P1][B20261130-finance-app] HTTP API with validation and CSV/backup export -> done 2026-11-30 (`api.test.js` covers CRUD/validation/balances/CSV/backup/auth; `make check`)
  - Done when: accounts/categories/transactions/budgets/settings/summary endpoints work with schema validation; expense requires payer account + category; transfer requires two distinct accounts; balances derive from transactions.
  - Ev: `money/server/test/api.test.js` (Fastify inject), `curl` checks against `127.0.0.1:8791`
- [x] **MNY-003** [P1][B20261130-finance-app] Web UI: dashboard, transactions, accounts, categories, reports, settings -> done 2026-11-30 (Playwright drove all six pages plus sheet/form flows; 0 console errors, 0 horizontal overflow at 1440 and 390)
  - Done when: expense entry captures amount, date, payer account, payee, category; month navigation; budget and daily-limit progress; responsive down to 390px.
  - Ev: built `web/dist` served by the API; screenshots in `money/.cache/screens/`; audit script `.cache/audit.mjs`
- [x] **MNY-004** [P2][B20261130-finance-app] Seed accounts/categories/budgets from the 2026-11 plan -> done 2026-11-30 (fresh DB: 12 accounts, 30 categories, 3800 CNY monthly budgets, 50 CNY daily limit; `MONEY_NO_SEED=1` verified in tests)
  - Done when: first run creates the 12 accounts, expense/income category tree, 3800 CNY monthly budgets, 50 CNY daily limit; `MONEY_NO_SEED=1` leaves the book empty.
  - Ev: `money/server/seed-data.js`, `GET /api/bootstrap`
- [x] **MNY-005** [P1][B20261130-finance-app] Makefile, docs, end-to-end verification, commit -> done 2026-11-30 (commit `da9f6906`, `make help`/`check`/`build`/`format-check` pass, 19 tests, no push)
  - Done when: `make help`, `make test`, `make build`, `make run` work from a clean checkout; README (Chinese) and `docs/operation.md` state setup, backup, security limits; commit has code only, DB ignored.
  - Ev: `money/Makefile`, `money/README.md`, `money/docs/operation.md`, `git show --stat da9f6906`

### Batch B20261130-auth-nav — tinyauth and personal homepage (done)

- [x] **MNY-007** [P1][B20261130-auth-nav] Put the ledger behind tinyauth and add it to the homepage nav -> done 2026-11-30 (unit on 8791 active; gated request 302 to `/login?login_for=app&redirect_uri=...`; homepage API reports `running`; global lessons written)
  - Done when: `https://money.eqr.hosts.d3v.cn/` requires a tinyauth session, the app stays loopback-only, the homepage row links there and shows the unit state, and both procedures are in `~/.agents/lessons/`.
  - Ev: `money.service` + `make service-install`; `curl` 302/200 checks; `tools/homepage/data/01-个人.csv`; `~/.agents/lessons/20261130-tinyauth-service-onboarding.md`, `20261130-homepage-csv-navigation.md`

### Batch B-backlog — unplanned (open)

- [ ] **MNY-006** [P3][B-backlog] Recurring transactions and monthly fixed-expense reminders
  - Done when: fixed costs (phone, LLM, course, insurance) can be scheduled and posted with one click.

### Batch B20261201-child-payees — child category and payee report (done)

- [x] **MNY-008** [P1][B20261201-child-payees] Add the 孩子 expense category to the seeded tree and migrate existing books -> done 2026-12-01 (seed + `migrateData()` v2; live `money.db` backed up then restarted, `user_version` 1 -> 2, 孩子 id 32 with 零花钱/学费/衣物/玩具/医疗)
  - Done when: a fresh book ships the tree, an existing book gains it exactly once without touching user data, and the transaction sheet offers its children.
  - Ev: `money/server/seed-data.js`, `money/server/db.js` (`migrateData`/`backfillChildCategory`), `money/server/test/lib.test.js` ("the v2 data migration backfills the 孩子 category once"), `sqlite3 data/money.db "select user_version from pragma_user_version;"`
- [x] **MNY-009** [P1][B20261201-child-payees] Payee ranking panel on the reports page -> done 2026-12-01 (`by_counterparty` in the summary API, panel with amount/count/share bars; desktop and 390px both clean)
  - Done when: `/api/summary` ranks the month's expenses by payee (blank payees folded into one bucket), the reports page lists them with share, and totals reconcile with the expense total.
  - Ev: `money/server/query.js` (`byCounterparty`), `money/web/src/pages/ReportsPage.tsx`, `money/server/test/api.test.js` ("summary ranks payees by month..."), `money/docs/operation.md` 验证记录（2026-12-01）

### Batch B20261202-category-taxonomy — 2026-12 category breakdown (done)

- [x] **MNY-010** [P1][B20261202-category-taxonomy] Split 加油/停车, rename 公共交通, add 车险/培训/医疗健康保险 and the 孙秀 fixed cost -> done 2026-12-02 (seed + `migrateData()` v3; live `money.db` backed up, `user_version` 2 -> 3; 22 tests pass; UI shows the new trees and the 3000 CNY budget)
  - Done when: a fresh book seeds the new tree, an existing book is migrated in place without deleting categories or transactions (`加油停车` is renamed to `加油`), and `孙秀` carries a `*` budget of 3000 CNY.
  - Ev: `money/server/seed-data.js`, `money/server/db.js` (`backfillCategoryChanges`), `money/server/test/lib.test.js` ("the v3 data migration ..."), `money/docs/operation.md` v3 section, `.cache/verify-categories.mjs` (12/12), `.cache/verify-budget-ui.mjs` (5/5), `sqlite3 data/money.db "select user_version from pragma_user_version;"`

### Batch B20261202-tags — transaction tags (done)

- [x] **MNY-011** [P1][B20261202-tags] Free-form tags on transactions, with a per-tag page and statistics -> done 2026-12-02 (tag tables at `user_version` 4; `/api/tags`, `/api/tags/:name`, `budget`-style `?tag=` filter; tag page with totals, monthly trend, category/account breakdown and the full ledger)
  - Done when: a transaction accepts zero or many tags, the ledger can filter by one, and the tag page shows both its statistics and every tagged row.
  - Ev: `money/server/query.js` (`listTags`, `tagReport`, `setTransactionTags`), `money/web/src/pages/TagsPage.tsx`, `money/web/src/components/TagPicker.tsx`, `money/server/test/api.test.js` (tags attach/filter/report/delete, 12-tag cap), `.cache/verify-tags.mjs` 20/20

### Batch B20261205-ledger-polish — 2026-12 report fixes (done)

- [x] **MNY-012** [P1][B20261205-ledger-polish] Month ruler averages over elapsed days and draws the average line -> done 2026-12-05 (current month 1st..today, finished month all days, future month none; dotted line beside the limit, footer states 高于/低于日限)
  - Done when: the footer's 日均 matches the month-to-date average, and a month that has not started shows no average.
  - Ev: `money/web/src/components/charts.tsx`, `.cache/verify-ruler-average.mjs` 19/19, `.cache/verify-ruler-periods.mjs` 4/4
- [x] **MNY-013** [P1][B20261205-ledger-polish] Split budget spend into inside/outside and link 预算外 into the ledger -> done 2026-12-05 (`spent_cents` now covers budgeted categories only, `outside_cents`/`outside_count`/`outside_categories` added; header figure links to `#/ledger?budget=outside`, which the API honours via `budgetedCategoryIds()`)
  - Done when: 预算内 + 预算外 equals the month's expenses, and the filtered ledger sums to the displayed 预算外 figure.
  - Ev: `money/server/query.js`, `money/web/src/pages/ReportsPage.tsx`, `money/web/src/pages/LedgerPage.tsx`, `money/web/src/route.ts`, `.cache/verify-budget-outside.mjs` 21/21, `.cache/verify-budget-link.mjs` 12/12
- [x] **MNY-014** [P2][B20261205-ledger-polish] Account flow lists only accounts that moved money -> done 2026-12-05 (`HAVING expense_cents > 0 OR income_cents > 0`; transfers excluded; zero cells stay muted for the rows that do show)
  - Done when: an account with no income and no expense is not rendered, and a shown row still prints ¥0.00 in its empty column.
  - Ev: `money/server/query.js`, `.cache/verify-account-flow.mjs` 16/16
- [x] **MNY-015** [P1][B20261205-ledger-polish] 家居/妻子 trees plus children under 人情往来 and 娱乐 (v5) -> done 2026-12-05 (`backfillLifestyleCategories`, `user_version` 4 -> 5, live book backed up and migrated; two 礼物 rows coexist under different parents)
  - Done when: a fresh book seeds the trees, an existing book gains them once, and 记一笔 offers every new leaf.
  - Ev: `money/server/seed-data.js`, `money/server/db.js`, `money/server/test/lib.test.js` (v5 test), `.cache/verify-categories-v5.mjs` 47/47

- [x] **MNY-016** [P2][B20261205-ledger-polish] Report 支出分类 panel switches between 细分 and 大分类 statistics -> done 2026-12-05 (aggregates `summary.by_category` leaves onto their root via parent_id, share recomputed; `money.reportCategoryLevel` in localStorage; the ledger keeps recording subcategories - an earlier picker-side switch in `3e1149f13` was reverted)
  - Done when: the panel can show root totals that add up to the month's expenses, the choice survives a reload, and recording is unchanged.
  - Ev: `money/web/src/pages/ReportsPage.tsx`, `.cache/verify-report-level.mjs` 19/19
