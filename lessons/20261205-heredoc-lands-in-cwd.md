# heredoc 目标落在当前目录，`cd` 失败也照写

## 现象

```bash
cd /tmp/seoshot && cat > gsc-test.js <<'JS'
...
JS
```

`/tmp/seoshot` 已经被清掉了（`/tmp` 会跨天清理），bash 报
`cd: /tmp/seoshot: 没有那个文件或目录`，**但 `cat > gsc-test.js` 还是执行了**，
文件被写进当时的工作目录 —— 一个 git 仓库的根目录。`node gsc-test.js` 随后报
`Cannot find module '/…/WLB/gsc-test.js'`，才发现。

## 为什么

重定向（`>`）由 shell 在执行命令**之前**打开，`cat` 自己不看目录是否存在；
`cd` 失败后 `&&` 确实短路了后面的命令，但那条 `cat` 和 `cd` 不在同一条 `&&`
链上时（多行脚本里很容易写成两条独立语句），就照写不误。
`set -e` 也救不了：`cd` 失败的退出码被下一条命令覆盖。

## 下次怎么做

测试脚本、临时输出这类产物，第一行先建目录再写，并且写在同一行：

```bash
mkdir -p /tmp/seoshot && cd /tmp/seoshot && printf '%s\n' '...' > gsc-test.js
```

在 session 里跨天复用一个 `/tmp` 子目录时，**每次先 `mkdir -p` 再 `cd`**，
不要假定上一轮的目录还在。跑完 `git status --short` 看一眼工作区有没有多出
不该有的文件——这是唯一能立刻发现产物落错地方的手段。

## 关联

`/tmp` 跨天清空这条，连同"reboot 后 /tmp 全新"一起记住：任何依赖上一轮
`/tmp/<topic>/` 残留的步骤都要能重建。
