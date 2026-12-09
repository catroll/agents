# The worker that publishes "stopped" is the worker that must be stopped

2026-12-07, `winnie-roomd`: the room camera kept recording after "turn off
monitoring", and the console showed a picture from 23 minutes earlier.

## Signal

`POST /release` returned `camera: running` (or a 503 after a client timeout)
while `data/camera/paused` was written, so the owner's press looked accepted but
the camera stayed on. In the daemon log: one `Traceback` on a non-capture thread
ending in

```
subprocess.TimeoutExpired: Command '['ffmpeg', ..., '-i', '/dev/video0', ...]' timed out after 2 seconds
```

and after it, no `camera running` line again for hours.

## What happened

Two independent faults compounded.

1. `FfmpegCapture.stop()` does `proc.terminate(); proc.wait(timeout=2)` and lets
   `TimeoutExpired` escape. When a UVC camera has fallen off the bus, ffmpeg sits
   in an uninterruptible `ioctl` and cannot be killed in 2 s. `stop()` was called
   from the `finally` of the only capture function, so the exception escaped that
   function and **ended the capture thread** — the thread that also implements
   `paused`, `release()` and the retry loop.
2. `release()` then had nothing to talk to: it set the flag and polled
   `state()["camera"] != "paused"` for 3 s, a state only the dead thread could
   publish, and answered with whatever state was last written (`running`). The
   HTTP layer proxied that verbatim, so the UI re-enabled "turn off monitoring".

So the control path was "wait for the thread you are trying to stop to tell you
it stopped". A crash in that thread converts a recoverable stall into a resource
that can never be released.

## What the shape must be

- **An off switch acts on the resource, then reports.** `release()` stops the
  capture itself (kill the process group, cancel the stream) and returns
  `paused` because the device is free — not because another thread agreed.
- **Nothing on a control path waits unboundedly on hardware.** `stop()` signals
  and returns; it never `wait()`s on a process holding a stuck device.
- **No worker dies silently.** The capture loop catches at its own boundary and
  publishes `error`; the thread is the health of the daemon.
- **A blocking read needs a cancel path.** `read()` on a pipe does not time out,
  so the frame loop polls a queue in 0.25 s slices against a separate stall
  deadline, and checks a cancellation event each slice. `stop()` closes the pipe
  so the reader exits instead of leaking into the next session.
- **A "live" view has an age.** The newest JPEG was kept after the camera went
  quiet, so `/snapshot` served a 23-minute-old frame with 200 and the page showed
  a frozen room beside a `running` badge. A live route must refuse a frame older
  than its poll interval.

## Check that catches a regression

`packages/winnie-senses/tests/test_frames.py::StopTest` stops a fake process that
ignores signals and asserts `stop()` returns in under a second;
`tests/test_service.py` asserts `release()` reports `paused` even with a capture
thread that is still blocked. Manual: unplug the camera, `POST /release`, expect
`paused` in well under a second and no traceback in `roomd.log`.

Project record: `winnie/docs/lessons/20261207-camera-control-path-died.md`.
