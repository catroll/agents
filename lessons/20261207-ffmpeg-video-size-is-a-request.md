# `ffmpeg -video_size 960x720` returns 1280x720: `-video_size` is a request, not a guarantee

2026-12-07, `packages/winnie-senses` (winnie room camera, /dev/video0).

## Signal

None. That is the whole problem.

```sh
ffmpeg -f v4l2 -input_format mjpeg -video_size 960x720 -i /dev/video0 \
       -c copy -f mjpeg -frames:v 3 -y /tmp/probe.mjpeg    # exit 0, no warning
ffprobe -v error -show_entries stream=width,height -of csv=p=0 /tmp/probe.mjpeg
# 1280,720      <- not 960,720
```

`v4l2-ctl --list-formats-ext` is not installed on this host, so the supported
modes have to come from ffmpeg:

```sh
ffmpeg -hide_banner -f v4l2 -list_formats all -i /dev/video0 2>&1 | head
# Compressed: mjpeg : 640x480 640x360 1280x720 1280x960 1920x1080 2560x1440
```

960x720 is not in that list. The driver silently substituted the nearest mode it
had, and the difference was not cosmetic: 960x720 is 4:3 and the substituted
1280x720 is 16:9, so the framing changed and every normalised (0..1) region —
the detection masks — slid to the wrong place while the config still said
960x720.

## Cause

`-video_size` on a V4L2 input selects what to *ask* the device for. The driver
picks a supported mode, and ffmpeg reports no error when the answer differs.
Nothing downstream compares the delivered frame with the request.

## Fix and check

- Treat the requested capture size as a request: read the delivered frame and
  compare. `PIL.Image.open(BytesIO(jpeg)).size` parses only the header, so it
  costs microseconds and does not decode pixels.
- Warn loudly on a mismatch, and report requested and actual separately
  (`capture_resolution` / `capture_resolution_actual`) instead of one
  `resolution` field that hides which of the two it means.
- When the mode is not available, capture at a supported mode with the *same
  aspect ratio* and scale on purpose (here: 1280x960 -> 960x720, Lanczos at mux
  time) rather than accepting the driver's nearest guess.
- The check that catches it next time: a unit test that feeds a frame of one
  size to a service configured for another and asserts the warning, plus an
  end-to-end `ffprobe` on a file the daemon actually wrote.

Same trap applies to `-framerate`, `-input_format` and `-pix_fmt` on V4L2: all
are requests, and the driver may answer differently in silence.

Project-specific fallout (normalised masks shifting with the aspect ratio):
`~/Projects/Mine/winnie/docs/lessons/20261207-camera-mode-is-a-request.md`.
