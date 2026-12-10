# A trailing `&` on an `&&` chain backgrounds the whole chain, so later lines race it

**Signal.** A config file is written twice in one bash call — once by a backgrounded
setup chain, once by a foreground line — and the file ends up holding the *earlier*
value. The feature under test then looks broken: the page kept rendering the old
layout after the toggle was flipped, with no error anywhere.

**Cause.** `cd dir && cp a b && nohup server &` parses as
`(cd dir && cp a b && nohup server) &` — the ampersand applies to the entire AND-list,
not just `nohup`. Everything before it, including the `cp` that prepared the state,
now runs concurrently with the `sleep`/`curl` lines that follow. The ordering the
script appears to describe left-to-right does not exist. Nothing reports it: both
writes succeed, and the reader just sees a stale value.

**What works.** Give the setup its own call and background only the single process:
`( cmd1; cmd2 ) && nohup ... > log 2>&1 &` still backgrounds the pair, so put setup
first, verify it (`cat` the file), and start the server in a separate call. When a
backgrounded step and a foreground step both own the same file, never put them in
one invocation.

**The check that would have caught it.** After the flip, read the file back in the
same call (`cat config.json`) instead of only asserting on the rendered output — a
stale file and a code bug produce the same page, and only one of them is real.
Confirm the server reads it by touching the file in a *separate* call and re-curling.
