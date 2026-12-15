# apply_patch with no file header reports success and writes `+` prefixes

**Trigger**: an `apply_patch` body starts with `*** Begin Patch`, then content
lines, but never names a target with `*** Update File:` or `*** Add File:`.

**Observed**: the call returned `Updated file` (no path) and the target file was
written with every body line prefixed by `+` — headings, table separators and
code fences all corrupted. The tool did not reject the malformed patch.

**Check**: after any patch, run `grep -n '^+' <file>` on the target; a healthy
result is no match. Also `head` the file when the patch was large. Always include
the `*** Update File: <path>` header, even when replacing a whole file.

**Why it matters**: silent success on malformed input is worse than an error;
the prefix corruption looks like a normal diff and survives review unless the
rendered page is checked.
