# `adb install` prints nothing and never returns

Symptom: `adb install -r <apk>` (even 74 MB) sits for minutes with no output;
`ps -o etime -C adb` shows the process alive; `adb devices` and `adb shell echo`
work normally, so the cable and authorization are fine.

Cause: the phone's package installer has staged the session and is waiting for
a human. Huawei/EMUI with the screen dozing shows no dialog until the phone is
unlocked, and `adb install` blocks on it. Confirm before touching anything:

```sh
adb shell dumpsys window | grep -E "mCurrentFocus|mFocusedApp"
#   mFocusedApp=ActivityRecord{... com.android.packageinstaller/.InstallStaging}
adb shell dumpsys power | grep mWakefulness=
#   mWakefulness=Dozing
```

`InstallStaging` focused + `Dozing` is the answer: ask the owner to unlock and
tap 继续/安装; do not send keyevents to guess at a PIN. The same adb process
completes on its own once they confirm (`Performing Streamed Install` /
`Success`), so leave it running rather than killing and retrying.

Verify with `adb shell dumpsys package <pkg> | grep lastUpdateTime` — an install
that "succeeded" while `lastUpdateTime` still shows the old build installed
nothing. A screenshot is not needed (and a 15 KB `screencap` is just a blank
screen), but it is not a substitute for the two dumpsys lines above.
