# A log opened before `rm` keeps writing to a file nobody can read

**Signal.** A verification harness writes zero lines for minutes while the
service under test is provably making requests (`server.log` shows the sync
running). `ls -l the.log` shows an empty or freshly created file, or ENOENT, and
restarting the *writer* does not change anything.

**Cause.** `LOG=open('/tmp/x/ua.log','a')` was executed by a long-running
process (a Python proxy started earlier). A later `rm -f ua.log` unlinked the
directory entry but the process still holds the inode and keeps appending to
it. The path now points at nothing; a *new* file with that name, created by a
later `ls`-triggered check or a second run, is a different inode and stays
empty. Two restarts of the service under test cannot fix it, because the stale
handle belongs to the *recorder*, not the service.

**What works.** Restart the process that owns the log handle after deleting the
file, or avoid reopening the question entirely: have the recorder write to
stdout and capture with `> proxy.log 2>&1`. With stdout, `rm proxy.log` plus a
restart of the recorder is the only state that matters, and `python3 -u`
plus `flush=True` keeps lines visible.

**Check before concluding "the feature is broken":** `ls -l <file>` shows size 0
*and* the timestamp of the recorder's last start, while the service log shows
successful calls. That combination means the writer's handle predates the
current file. Confirm with `ls -l /proc/<recorder-pid>/fd | grep <file>` — the
link target ends in `(deleted)`.

**Symptom that misleads.** The harness printed `requests recorded: 0` twice with
different environment fixes in between (secret key, base URL), which reads like
two independent bugs. Both were the same stale handle. When a zero-count
survives a change that should have mattered, suspect the observer first.
