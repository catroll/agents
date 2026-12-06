# Info Panel (info-panel) — TODO

> Project: ~/Projects/Mine/WLB/tools/info-panel
> Prefix: IP
> Next ID: IP-015
> Updated: 2026-12-06

## Theme: 本机信息面板（一页一数据源）

### Batch B20261205-info-panel — 域名、首页入口与第一个消耗页面 (target 2026-12-05, done)

- [x] **IP-001** [P1][B20261205-info-panel] 建立 Go 服务与可扩展的 panel 模型
  - Done when: `make check` 通过；注册一个 panel 即产生 `/xxx/`、`/api/xxx` 与导航项
  - Ev: `tools/info-panel`（Gin + `log/slog`，模板 embed）；`go test ./...` 19 个测试函数通过；`panel` 接口见 `page.go` -> done 2026-12-05
- [x] **IP-002** [P1][B20261205-info-panel] 第一个页面：DeepSeek 官方 + 中转站 hualong-ai 的 token/金额
  - Done when: 7/14/30 天与自定义区间可用；分日明细、按 Key·模型、按分组、按次计费齐全；两家口径归一
  - Ev: 实测 14 天页面 5 张表 + SVG 柱状图；中转站 12-01～12-05 日表与 groups 合计一致；DeepSeek 30 天 30 个日桶与 amount 分桶相加一致 -> done 2026-12-05
- [x] **IP-003** [P1][B20261205-info-panel] 部署 `info.eqr.hosts.d3v.cn` 并加入首页
  - Done when: 服务 active 且只监听 127.0.0.1；未登录 302 到 tinyauth；首页「服务」列显示该站点与 running 状态
  - Ev: `systemd-user:info-panel.service` active，`ss` 仅 8794 回环；`caddy-config-put` 备份 `Caddyfile.bak.20261205111533`；`curl --resolve` 得 302 到 `redirect_uri=https%3A%2F%2Finfo.eqr.hosts.d3v.cn%2F`，伪造 `Remote-User` 仍 302；首页 `/home/api/services` 显示 running -> done 2026-12-05
- [x] **IP-005** [P2][B20261205-info-panel] 第二个页面：程序清单（读 pathtracker 的扫描结果）
  - Done when: `/programs/` 展示最新 `commands-*.csv`（来源/仓库筛选、搜索、分页），`/api/programs` 可用，`make check` 通过
  - Ev: 快照 `commands-20261204-224542.csv` 4,063 条 / 41 页；`?via=apt`、`?q=firefox`（含遮蔽路径）、`?source=not-indexed` 实测；`TestProgramsPageRendersFully` 断言整页渲染完整 -> done 2026-12-05
- [x] **IP-007** [P1][B20261205-info-panel] 本地历史缓存 + 定期采集
  - Done when: 每日 timer 跑 `-collect`；页面读历史并标「历史」；上游失败可用快照渲染；`make check` 通过
  - Ev: `data/history.json` 0600（deepseek 28 天、hualong 5 天）；`info-panel-collect.timer` 下次 12-06 00:11；临时实例 21 天快照在 `/usage/?days=30` 显示「历史」并计入合计 -> done 2026-12-05
- [x] **IP-008** [P1][B20261205-info-panel] token 设置页（`/settings/`）
  - Done when: 登录后可改两个 token 并立即生效；未登录/跨站被拒；只回显末四位
  - Ev: 无 `Remote-User` 403、跨站 403、带身份 303 且文件 0600 保留其它行；页面显示 `••••••••M1tU`；「立即采集一次」303 -> done 2026-12-05
- [x] **IP-009** [P1][B20261205-info-panel] 采集持续失败时页面提示
  - Done when: 连续失败达阈值后每个页面顶部有提示并链接设置页；历史停更也会提示；恢复正常自动消失
  - Ev: 临时实例连败 3 次横幅含数据源/次数/时间/错误/链接；`TestAlertNeedsRepeatedFailures`、`TestAlertClearsAfterSuccess`、`TestAlertWhenHistoryStopsGrowing`、`TestUsagePanelRecordsPageFetchFailures` 通过；线上健康态 0 条提示 -> done 2026-12-05
- [x] **IP-010** [P1][B20261205-info-panel] 账户余额与低余额标红
  - Done when: 两家余额进页面，低于阈值标红；与用量同一套缓存/历史/失败提示
  - Ev: 线上「余额合计 ¥17.34」、中转站 ¥9.54、DeepSeek ¥7.80；阈值调 15 时 3 张 `card danger`；`-collect` 写入 balance；`balance_test.go` / `cache_test.go` / `usage_test.go` 相关用例通过 -> done 2026-12-05
- [x] **IP-011** [P1][B20261205-info-panel] 修复设置页保存报「跨站请求被拒绝」
  - 根因：Chromium 在该表单上发 `Origin: null`，老代码只比 Origin 主机；改为以 `Sec-Fetch-Site` 为准，Origin 作第二信号
  - Ev: 浏览器形态请求（Host + Origin: null + Sec-Fetch-Site: same-origin）由 403 → 303 且凭证不变；cross-site/same-site/none 仍 403；4 组单测；已部署 16aedc175 -> done 2026-12-06
- [x] **IP-012** [P1][B20261205-info-panel] 定期保活请求（curl + 间隔）
  - Done when: 配置里贴 curl 与间隔即可定期发送；解析出方法/URL/头/体；支持 `${INFO_PANEL_*}`；设置页可手动发一次
  - Ev: 解析与发送单测（含 2xx/401/ticker，`-race` 通过）；临时实例缺 UA → 429 记录，补 UA → 303 HTTP 200；页面只显示无 query 的 URL 与计数 -> done 2026-12-06
- [x] **IP-013** [P1][B20261205-info-panel] 保活执行记录与详情页
  - Done when: 每次执行保存请求头/请求体/响应头/响应体；设置页列表 + 详情页；仅登录可见
  - Ev: `data/keepalive.json` 0600、保留最近 50 条；详情页四段渲染完整；无身份 403、未知 id 404；单测覆盖记录/裁剪/详情 -> done 2026-12-06
- [x] **IP-014** [P1][B20261205-info-panel] 保活请求支持页面配置（curl + 间隔）
  - Done when: 设置页可填 curl/间隔/启用，保存即生效；覆盖 config.yaml 但不改写它
  - Ev: `data/keepalive-config.json` 0600（enabled/interval/updated_by）；保存后运行状态与下一次时间更新、无需重启；非法间隔/curl 不落盘；单测覆盖保存/应用/回退 -> done 2026-12-06
- [x] **IP-004** [P2][B20261205-info-panel] 备份与恢复纳入 eqr
  - Done when: `collect.sh` 有 `service info-panel user` 块，采集产出 `services/info-panel/` 与 unit；token 文件不被采集
  - Ev: `eqr/collect.sh` 采集（退出 1 仅为 4 个已知 root-only 告警）；`eqr/services/info-panel/`、`eqr/host/systemd/user/info-panel.service` 生成；`info-panel.env` 按 `*.env` 规则跳过 -> done 2026-12-05

### Batch B-backlog — 未排期 (open)

- [ ] **IP-006** [P3][B-backlog] 第三个信息页（数据源待定）
  - 候选：New API 站点访问量、家用账簿月报、证书到期；实现方式见 `docs/operations.md` §1
  - Done when: 新页面有自己的 `panel` 实现与模板，注册后导航可切换，`make check` 通过
