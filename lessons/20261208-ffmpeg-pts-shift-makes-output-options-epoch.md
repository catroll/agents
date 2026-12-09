# drawtext's `localtime` and `gmtime` are both the encoder's clock

2026-12-08, `winnie-roomd` clip playback: a burned clock that never moved, then
an audio-only clip.

## Signal

Two symptoms from the same change — adding a wall clock onto a re-encoded clip:

- Every frame of a clip carried the time the clip was **built** (01:20), not the
  time the frame was recorded (20:16 from yesterday). It looked plausible, which
  is why it survived a width check and a "the file has a clock" check.
- After adding an audio track, `ffprobe` on the output showed
  `duration=1796663940` (≈ 57 years), and with `-t 60` the clip contained
  **audio only** — no video stream, exit code 0, no stderr.

## Why

1. In `drawtext`, `localtime` and `gmtime` are **the time at which the filter
   runs** (`time(NULL)`), in local and UTC form. Neither reads the frame. Only
   the `pts` expansion does, and `pts:localtime` renders that timestamp as a
   local wall clock. A clock burned into old footage must use
   `text='%{pts\:localtime}'` on a PTS shifted to the recording's Unix time
   (`setpts=PTS+<epoch>/TB`). The `\:` is required: the colon inside the
   expansion collides with the filter option separator, and without single
   quotes around the text the parser eats the following comma too.
2. Shifting PTS also moves the timeline the muxer sees. Every later output-side
   time option is measured on it: `-t 60` then means "stop 60 s after the frame
   time" — nothing — so the video is dropped. A container whose only stream
   starts at the epoch also reports a ~57-year duration.
3. `-ss`/`-t` placed **before** an `-i` are input options for that input and are
   unaffected by the output timeline — which is where a duration cap belongs.

## The shape that works

```
fps=3,setpts=PTS+<epoch>/TB,
drawtext=...:text='%{pts\:localtime}':...,
setpts=PTS-<epoch>/TB
```

- shift → draw → shift back, so the burn sees the frame's wall clock while the
  container keeps 0-based timestamps (duration 60.0, seeks work);
- cap an audio slice with `-ss N -t N -i audio.opus`, never with an output `-t`;
- the cap is `min(60, segment duration)`, so a partial minute does not play
  sound after its picture ends.

## Check that catches it

Two frames 30 s apart must differ **in the clock crop** — and the comparison has
to select frames by number (`select='eq(n,15)+eq(n,120)'`), not by `-ss`: a seek
can land on a different picture and make a static clock look like it changed.
Assert `ffprobe format=duration` ≈ 60, and that **both** `codec_type` values are
present, because a dropped video stream still exits 0.

Related: `20261207-ffmpeg-video-size-is-a-request.md` (another case of ffmpeg
answering something other than what was asked, silently).
