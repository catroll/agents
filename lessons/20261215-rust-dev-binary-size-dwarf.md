# Rust dev 二进制巨大时先分段看：80% 常是依赖树的 DWARF

2026-12-15 在 `~/Projects/PlayGroup/rust/hello-gpui`（GPUI hello world）量到 590MB；结论适用于任何依赖树较大的 Rust 工程。

## 症状与判据

一个 53 行的 hello world，`cargo build` 产物 590.1MB。逐段拆开：

```sh
size -A <bin> | sort -k2 -rn | head        # 各段大小
nm -C --defined-only <bin> | wc -l         # 符号数
```

| 类别 | 大小 |
| --- | --- |
| DWARF（`.debug_*`） | 474.4 MB |
| 符号表（`.symtab` + `.strtab`） | 46.2 MB |
| 代码 + 数据 | 69.4 MB |

注意 `objdump -h` **会隐藏** `.symtab`/`.strtab`（本例 46.2MB，占文件 8%），要对账就用 `readelf -SW` 的 section header。

## 成因（都是 Cargo/rustc 默认值）

- `dev` profile 是 `debug = true`（`-C debuginfo=2` 全量）、`strip = "none"`、`opt-level = 0`、`codegen-units = 256`，**对依赖同样生效**：整棵依赖树带 DWARF 静态链进同一个二进制。641 个依赖的 GPUI 树因此带 474MB DWARF。
- `codegen-units` 大且不做跨 CGU 去重 → `.debug_str` 里大量重复的类型/名字字符串（本例 239.2MB；`.debug_info` 154.7MB）。
- 泛型在**使用方** crate 单态化（Cargo 文档 "Overrides and generics"），所以主 crate 只有几十行也可能带上可观 DWARF（本例 8.0MB）。
- 排除项：`-C link-dead-code` 的默认值是 `false`（即默认去死代码），**不是**体积来源，不要先怀疑它。

## 做法（按需要选，都是先量再选）

```toml
# 依赖不带调试信息，本 crate 保留；"*" 只匹配依赖、不含 workspace 成员
[profile.dev-slim]
inherits = "dev"

[profile.dev-slim.package."*"]
debug = false
```

| 做法 | 本例体积 |
| --- | --- |
| 只砍依赖 DWARF | 590.1 → 117.2 MB |
| 再 `strip`（或 profile 里 `strip = "symbols"`） | → 69.4 MB |
| `cargo build --release` + `strip` | → 37.6 / 27.6 MB |

## 边界

`strip = "symbols"` 之后 panic backtrace 只剩地址，需要崩溃定位时用 `strip = "debuginfo"`（保留符号、去掉调试段）。GPUI 的具体数字见看板 PG 项目 lesson `20261215-gpui-binary-size`。
