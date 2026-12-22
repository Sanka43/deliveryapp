# Asset licenses (mnd_rider)

## Ride alert sounds

Files: `assets/sounds/ride_alert_{classic,bell,horn}.mp3`, copied to
`android/app/src/main/res/raw/` for the notification channels.

All three were synthesised from scratch for BRUM on 2026-12-21 with FFmpeg's
`aevalsrc` tone generator (sine waves and envelopes, no samples or third-party
recordings). They are dedicated to the public domain under
[CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/).

| File | Sound |
| --- | --- |
| `ride_alert_classic.mp3` | Two-tone beep, 880 Hz / 1320 Hz |
| `ride_alert_bell.mp3` | Decaying bell, 1046 Hz with harmonics |
| `ride_alert_horn.mp3` | Pulsed horn chord, 330 Hz + 415 Hz |
