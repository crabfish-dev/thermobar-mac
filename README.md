# ThermoBar
A lightweight, local-only macOS menu bar utility for Apple Silicon, developed and tested on an M3 Max. Double-click the installed ThermoBar.app; no Terminal or root access is needed. The menu bar shows the highest currently readable temperature from Apple SMC keys Tp05, Tp0D, and Tp0L. Click it to see individual sensor readings, Apple's official thermal state, last update, manual refresh and Quit.

## Accuracy and compatibility
Apple publishes thermal-state categories but no stable public API for absolute CPU temperature. Temperature reads use the undocumented built-in AppleSMC user-client, and only read operations. Sensor keys and interface may vary across hardware or macOS versions; Apple does not publicly document the exact physical position of these keys. The displayed maximum is therefore **the highest sampled internal sensor**, not package maximum, chassis or room temperature. If all three readings fail or are invalid, the bar displays the official ProcessInfo thermal state instead; it never guesses a temperature. Serious/Critical states are direct OS reports, not thresholds derived from temperature. HID was probed and did not provide values on this device.

No drivers, root, hardware writes, network, tracking, power control, login item, or automatic startup. Polling uses a tolerant 10-second timer; reads on opening the menu refresh the underlying sensors.

## Build/test
`./scripts/build.sh` produces an ad-hoc signed arm64 app bundle; `./scripts/test.sh` runs decoder/aggregation checks and prints a real sensor snapshot. Requires Xcode command line tools. No external dependencies.
