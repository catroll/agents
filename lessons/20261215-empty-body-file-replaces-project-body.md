# 空 body 文件会把项目正文整段清空

## 现象

用 `eqr-task project update GP --description-file …` 这类**整段替换**命令写项目
信息时，`description.md` 是 0 字节，命令照常返回 `updated GP … (description,
requirements, roadmap)`，于是项目的 description 被替换成空串。

那一轮的空文件来自链条里被跳过的一步：

```bash
cp description.md requirements.md roadmap.md -t /tmp/gitpim-board/ &&
  python3 - <<'PY'   # 把 lessons 从 JSON 里写出来
```

`cp` 的源和目标在同一目录，报 `与 … 为同一文件` 并以非零退出；`&&` 正确短路，
后面的 `python3` 一步没跑，`lessons.md` 停在前一条命令留下的 0 字节。

## 为什么

- `project update` / `update --desc-file` 的语义是「给我什么就存什么」，空串是
  合法值（CLI 用空串清空 body），所以它不会替你拦空文件。
- 失败发生在**生成文件**的那一步，而报错发生在**另一个命令**上；只看最后一条
  命令的退出码，看到的是一次成功。

## 下次怎么做

1. 一个 body 一个 heredoc，一次写成；不要把「生成」和「另一件事」串在同一条
   `&&` 链上。
2. 写完整段替换之前先断言非空，一个命令里做完：

```bash
for f in description requirements roadmap lessons; do
  test -s "/tmp/gitpim-board/$f.md" || { echo "empty: $f"; exit 1; }
done
```

3. 正文是要**保留**的（例如 lessons），从 `eqr-task project show GP --json` 的
   `documents.lessons` 原样写到文件，同样跑一遍 `test -s`——保留段和新建段一样
   会因链条短路变成空文件。
4. 之后用 `eqr-task project show GP` 读回，确认四段都不是空串，再回话。

## 关联

- 链条里失败的那一步不会拦住后续独立语句：`20261205-heredoc-lands-in-cwd.md`、
  `20261210-ampersand-backgrounds-whole-chain.md`。
- 整段替换类命令的通用规则：替换前先读、写完读回（`eqr-task` skill §3）。
