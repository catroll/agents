# Backticks inside a double-quoted `git commit -m` message are command substitution

**Signal.** After

```sh
git commit -m "… an explicit summary (`summary_explicit`), and archive rows …"
```

the commit landed but the message printed

```
bash: 行 1: summary_explicit: 未找到命令
```

and `git log -1 --format=%B` showed `explicit summary\n(), and archive rows`
— the backticked word was executed as a command substitution and replaced by
empty output. The commit "succeeded", so nothing looks broken until someone
reads the message.

**Fix.** Pass the message on stdin with a *quoted* heredoc, which disables all
expansion:

```sh
cat > /tmp/commit-msg.txt <<'EOF'
… message mentioning `summary_explicit` … (backticks stay literal)
EOF
git commit --amend -F /tmp/commit-msg.txt   # unpublished commit: amend is safe
```

Or escape the backticks (`\``) / use single quotes around the whole message.
After any commit message containing backticks, `$`, or `!`, verify it with
`git log -1 --format=%B | cat -A` or `git log -1 --format=%B`.

Never `git push` first and discover this later: amending is only safe while the
commit is unpushed.

**Same trap outside git.** `eqr-task note H-8 "… `https://*.eqr.hosts.d3v.cn`
…"` printed `bash: 行 1: https://*.eqr.hosts.d3v.cn: 没有那个文件或目录` and
stored the sentence with the URL removed — the note "succeeded", so the loss is
invisible unless the task is re-read. The board stores Markdown, so code spans
are the normal way to write identifiers there; quote the whole argument with
single quotes (`eqr-task note H-8 '… `x` …'`) or use `--desc-file`. Re-read the
task (`eqr-task show`) after any note that mentions backticks, `$` or `!`.

**It bit again on 2026-12-10, in a note that also carried a command.** Writing
`eqr-task note E-10 "… 装成功后 … 修法：`sudo bash …/install.sh install`"` did not
just drop text: the shell *ran* both backticked commands first
(`sudo -n eqr-ops caddy-config-put` with an empty stdin, refused; `sudo bash
…/install.sh install`, no terminal) and then stored the sentence with the gaps.
The previous occurrence lost a URL, which is harmless; a backticked *command* is
an execution. Two habits: never interpolate command text into a double-quoted
argument (single-quote it, or write the command without spanning it in
backticks), and treat any stderr during `eqr-task note` as a signal that
something ran — the note itself still reports success.
