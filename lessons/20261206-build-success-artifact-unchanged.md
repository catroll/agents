# `BUILD SUCCESSFUL` + `N up-to-date` leaves the artifact's mtime and size alone

**Signal.** A build tool reports success in one second and says every task was
up-to-date, while `ls -l` on the artifact it prints still shows the date and size
from an earlier run. Here: Gradle 9.8.2, `make android` printing
`BUILD SUCCESSFUL` / `38 actionable tasks: 38 up-to-date`, and
`app-debug.apk` unchanged since 2026-11-18. It reads as if the build silently
skipped the code.

**Cause.** Both statements are true and independent. `UP-TO-DATE` means every
task input hashed the same as last time, so the task that writes the artifact was
skipped. Only the packaging task touches the file, so nothing rewrites it. The
harness then prints the artifact path anyway, naming a file it did not touch.

Diagnosis that ruled out the wrong causes here:

- touching a source file (mtime moved, content identical) left
  `compileDebugKotlin` `UP-TO-DATE` — input hashing is content-based.
- a real source edit ran `compileDebugKotlin`, then `dexBuilderDebug` hit the
  build cache and `packageDebug` stayed `UP-TO-DATE`.
- an environment change that actually reached a build input (`WINNIE_PUBLIC_URL`
  changed in a subshell that did not re-`source` the `.env`) ran
  `packageDebug`, moved the mtime, and reproduced the identical sha256 once the
  value was restored — the positive control showing the log was right all along.

**Checks.**

```bash
sha256sum <artifact>                                    # identity, not date
<build> --console=plain | grep -E '<package task>|actionable'
<build> --rerun-tasks                                    # force, when proof is needed
```

**Generalisable.** "The build succeeded" and "the artifact is new" are different
claims. Success means the tool's tasks were satisfied; an up-to-date task did not
write its output. Identify artifacts by hash, treat an unchanged mtime after an
up-to-date-only run as expected, and never infer "the compiler ignored my change"
from a timestamp.

Seen 2026-12-06 in `winnie` (`apps/android`, `make android`); details and the
Android-specific reproduction are in `apps/android` → `docs/LESSONS-android.md`.
