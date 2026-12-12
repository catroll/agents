# A merged spec picked the topology before the owner did

While merging two specs into one project, I decided on my own reading that the
merged service would run its own sshd, with a read-only SFTP subsystem and
per-root key scoping. The owner then said: SSH goes through the host's sshd, the
Android app connects to it directly, and the service must not maintain a second
SSH entry. Half the spec — the sshd listener, the SFTP handlers, the key ACL,
ANSI rendering and per-root keys — disappeared in one turn, and every section
that leaned on them had to be rewritten.

## The check

Before writing a merged specification, put the topology in one sentence and get
a yes:

    who runs which process, who connects to what, on which port, with whose credentials

Topology is not a detail: it decides which sections exist. "Merge project A and
project B" is compatible with either answer, so asking for the merge is not an
answer to it.

## Negative result

Neither source spec settled it: one said "no backend, direct SSH from the app",
the other was a server. The ambiguity was real — the mistake was resolving it
silently in a 400-line document instead of asking one question.

## Scope

Merged specs, architecture docs, ADRs, any plan that names who runs a service or
who terminates a connection.
