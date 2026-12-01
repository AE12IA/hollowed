# HOLLOWED staff alert audio

Upload `staff_alert.mp3` into this `assets/` directory on the `main` branch.

The JOIN-51 client downloads this file from:

`https://raw.githubusercontent.com/AE12IA/hollowed/main/assets/staff_alert.mp3`

A supported executor must expose `writefile` and `getcustomasset` (or `getsynasset`) for local MP3 playback. The file is not bundled yet: adding only this README does not enable the alert. Staff detection continues without audio when custom-asset playback is unavailable.
