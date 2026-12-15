# crates.io 的 crate CDN 在本机只有 ~25 KB/s，镜像快 300 倍

2026-12-15 在 `~/Projects/PlayGroup/rust/hello-gpui` 加 GPUI 实验时踩到。

## 现象

`cargo build` 长时间停在 `Updating crates.io index`，进度几乎不动。单独量同一个文件也慢：

```
$ curl -sS -o /dev/null -w 'bytes=%{size_download} speed=%{speed_download}\n' \
    --max-time 12 https://static.crates.io/crates/gpui/gpui-0.3.0.crate
bytes=338037 speed=28168          # 12 秒只下到 338 KB / 5.5 MB
```

同一台机器、同一个文件走镜像：

```
$ curl -sSL -o /dev/null -w 'bytes=%{size_download} speed=%{speed_download}\n' \
    --max-time 10 https://rsproxy.cn/api/v1/crates/gpui/0.3.0/download
bytes=5496906 speed=7674916       # 5.5 MB / 0.72 秒
```

`index.crates.io` 本身不慢（`config.json` 0.58 秒返回），慢的是 `static.crates.io` 上的 crate 包本身。GPUI 的依赖树是 641 个 crate / 450 MB，按 25 KB/s 要等几小时——**换源前不要开长编译**。

## 做法

镜像的下载地址写在镜像自己的 sparse index 里：`https://<mirror>/index/config.json` 的 `dl` 字段（先用 curl 读它，别猜路径）。用 `[source.crates-io] replace-with` 做**项目内**替换，不改全局 `~/.cargo/config.toml`：

```toml
# <project>/.cargo/config.toml
[source.crates-io]
replace-with = "rsproxy-sparse"

[source.rsproxy-sparse]
registry = "sparse+https://rsproxy.cn/index/"
```

容易踩的点：cargo 按**当前工作目录**向上查找 `.cargo/config.toml`，不按 `--manifest-path`。必须 `cd` 进放配置的那个目录再 `cargo build`，否则镜像静默不生效（仍走慢源）。

## 实测数据（2026-12-15，本机 16 核）

| 源 | 同一个 5.5 MB crate |
| --- | --- |
| `static.crates.io` | ~25 KB/s（12 秒超时只到 338 KB） |
| `mirrors.ustc.edu.cn` | 3.1 MB/s |
| `mirrors.aliyun.com` | 4.9 MB/s |
| `rsproxy.cn` | 7.7 MB/s |

换源后 `cargo build` 拉包 + 全量编译共 1m10s 完成。

## 边界与残余风险

用镜像等于把索引与 checksum 的来源从 crates.io 换成镜像方（cargo 仍按记录的 checksum 校验每个下载）。项目内单文件、删掉即回退官方源，所以放在项目里而不是全局。若镜像也不可达，先量 `static.crates.io`/`index.crates.io` 再决定，不要盲等。
