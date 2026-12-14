# Age guard on a file that keeps growing silently drops data

Symptom: recordings play with no sound for days, while the audio store grows
and `ffprobe` shows the master file is fine. `ffprobe` on the *served* clips
shows one stream (`video`) where the pair should be (`video`, `audio`).

Cause pattern: a reader decides whether a session file covers a moment by
testing the moment's **age against the session start** ("older than 3 h cannot
still be growing"). That is only true if the writer rotates. A recorder that
opens one file on start and keeps appending (cheap, continuous, no gaps) makes
the guard go stale itself: every minute past the threshold silently loses its
track. The data is on disk; nothing says so.

Checks that find it in one pass:

- `ffprobe -show_entries stream=codec_type` on a cached/derived file, not on the
  source. The derivative is what the complaint is about, and it is the artifact
  the muxer wrote.
- Compare an early minute (inside the guard) with a late one (outside): audio on
  the first, silence on the second dates the bug to the guard, not to the muxer.
- Call the slicer directly with two timestamps and print its answer; a `None`
  where a file exists is the whole diagnosis.

Fix both halves, not just the readable one:

1. Measure coverage from the **writer's own last write** (`st_mtime`, after a
   writer that flushes per packet) or from the container's end, never from an
   age threshold. A live file's mtime is the wall clock; a stopped one's is not,
   so a real gap stays a gap.
2. Make the writer **rotate**, so age and content agree and retention can delete
   a day without taking another day's data. Here: new file at local midnight.

Regression tests must set mtimes explicitly (`os.utime`) — a fixture that just
`write_bytes` gets mtime "now", which makes an age-based and a coverage-based
implementation both look correct.
