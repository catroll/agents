# A generator that owns an output directory deletes curated files in it

Trigger: a generator starts with `rm -rf <out-dir>` and the repository also keeps
hand-maintained files under that same directory; the first run of the generator
removes the curated file and the next run fails with
`missing <out-dir>/<name>/LICENSE`.

A third-party-notice generator rebuilt `licenses/` from `go list`. The Bootstrap
license is not a Go module and was committed by hand under
`licenses/bootstrap-5.3.9/`, so the first `rm -rf licenses` deleted it and the
session had to download it again. The generator's own guard then reported
"missing", which reads like a missing download rather than a self-inflicted
deletion.

Rules:

1. A generator may only delete what it generated. Keep generated output in a
   subdirectory it owns, or filter the rebuild to the files it would write and
   leave everything else alone.
2. If a hand-maintained file must live next to generated ones, copy it aside
   before the wipe and restore it after (and say so in the script), or make the
   generator refuse to run when the curated file is absent *before* deleting.
3. Test idempotency: run the generator twice from a clean checkout and verify the
   second run leaves the tree unchanged (`git status --short` empty) and all
   curated files still exist.

The same class of bug appears in "regenerate the config directory" and "rebuild
the docs tree" scripts: the destructive step comes before the check that the
inputs exist.
