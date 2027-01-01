# ThermoBar

Free and open source under the [MIT License](LICENSE). [Website and direct download](https://thermobar.crabfish.dev/).
A lightweight, local-only macOS menu bar utility for Apple Silicon, developed and tested on an M3 Max. Double-click the installed ThermoBar.app; no Terminal or root access is needed. The menu bar shows the highest currently readable temperature from Apple SMC keys Tp05, Tp0D, and Tp0L. Click it for the compact Overview, with separate Sensors and Activity tabs.

## Accuracy and compatibility
Apple publishes thermal-state categories but no stable public API for absolute CPU temperature. Temperature reads use the undocumented built-in AppleSMC user-client, and only read operations. Sensor keys and interface may vary across hardware or macOS versions; Apple does not publicly document the exact physical position of these keys. The displayed maximum is therefore **the highest sampled internal sensor**, not package maximum, chassis or room temperature. If all three readings fail or are invalid, the bar displays the official ProcessInfo thermal state instead; it never guesses a temperature. Serious/Critical states are direct OS reports, not thresholds derived from temperature. HID was probed and did not provide values on this device.

No drivers, root, hardware writes, network, tracking, power control, login item, or automatic startup. Polling is adaptive: nominal 30 seconds, fair 10 seconds, serious/critical or an open menu 5 seconds; a tolerant one-shot timer coalesces idle wakeups. Thermal state changes, wake and opening the menu refresh immediately. Sensor connection reuse, no closed-menu rebuilding, and updating the menu-bar title only when it changes reduce CPU and UI work. The sampled time is shown in the menu. On the M3 Max the community [iSMC sensor table](https://github.com/dkorunic/iSMC/blob/master/smc/sensors.go) associates Tp05, Tp0D and Tp0L with CPU Performance Group 1, 2 and 3; the app shows these labels alongside raw keys. This is not an official Apple mapping or exact core identity.

## Build/test
`./scripts/build.sh` produces an ad-hoc signed arm64 app bundle; `./scripts/test.sh` runs decoder/aggregation checks and prints a real sensor snapshot. Requires Xcode command line tools. No external dependencies. Launch the built app from Finder after compiling. The local ad-hoc signature is not distribution notarization.

## Minimal three-tab popover (1.3)
Click the menu-bar item for a compact Overview with an animated thermometer filling to the latest measured Celsius on a 0–100°C graphical scale (numbers are not clipped). The state color reflects macOS thermal pressure, not an inferred temperature threshold. Animation lasts 0.52 seconds and respects Reduce Motion; it stops when the menu closes.

Selecting the Activity tab samples the top three readable processes by recent CPU activity over approximately two seconds, excluding ThermoBar itself. The sample is on a utility queue and runs on entering Activity or choosing Resample (not when opening Overview); there is no background process enumeration, logging or history. A percentage of 100% represents one fully occupied CPU core. CPU activity is only a possible contributor to heat, not direct temperature attribution, and neither GPU activity nor inaccessible/new/exited processes are measured. Activity shows process coverage and sample time; Sensors keeps raw keys separate from friendly group names. The diagnostic command `ThermoBar --cpu-snapshot` prints the same read-only sample.

## Release screenshots (1.5)

![ThermoBar's four thermal-state appearances, Sensors and Activity. All temperatures and process measurements are illustrative.](docs/screenshots/contact-sheet.png)

[Nominal](docs/screenshots/nominal.png) · [Fair](docs/screenshots/fair.png) · [Serious](docs/screenshots/serious.png) · [Critical](docs/screenshots/critical.png) · [Sensors](docs/screenshots/sensors.png) · [Activity](docs/screenshots/activity.png)

These 2× Retina captures render the actual AppKit popover offscreen with clearly labeled fixture data. The installed release has no preview menu, demo launch argument or preview override. Real states come from macOS; temperatures remain measured. Developers can regenerate release assets with `./scripts/screenshots.sh`, which compiles a separate `THERMOBAR_DEMO` test harness (not the installed app). It uses the illustrative 65/82/95/102°C examples, not live readings or warning thresholds. The harness never reads private process lists, changes hardware, induces workload or applies system thermal overrides.

Apple documents [thermal-state categories](https://developer.apple.com/documentation/foundation/processinfo/thermalstate-swift.enum), not fixed per-sensor Celsius thresholds, and discourages heating a device with dummy workloads for testing in [Designing for Adverse Network and Temperature Conditions](https://developer.apple.com/videos/play/wwdc2019/422/). The example numbers are only design fixtures. For comparison, [TG Pro's tutorial](https://www.tunabellysoftware.com/support/tgpro_tutorial/) describes general temperature display colors, which are neither Apple thresholds nor universal to every component.

## Xcode and direct distribution

Open `ThermoBar.xcodeproj` in Xcode; select the ThermoBar scheme. The source target builds an Apple Silicon (`arm64`) macOS 13+ application with hardened runtime enabled. The XcodeGen specification is included in `project.yml` (regenerate with `xcodegen generate` only if necessary; generation is not required to build). For local development, choose your team under Signing & Capabilities or use `scripts/build.sh` for an ad-hoc build.

For a direct-download release, the account holder can select Product → Archive, then Organizer → Distribute App → Developer ID. Use the Upload destination for Apple notarization, wait for the archive to be ready, and export the notarized app. Xcode must be signed into the intended Developer account with an installed Developer ID Application certificate. Alternatively `DEVELOPMENT_TEAM=<your team ID> ./scripts/distribute.sh` archives, uploads using Xcode's existing account, exports, staples the ticket, verifies with Gatekeeper, packages a ZIP preserving the ticket, unpacks and re-verifies it, then produces SHA-256 checksums. It intentionally stops if the ticket is not available. See Apple's [notarization documentation](https://developer.apple.com/documentation/security/notarizing-macos-software-before-distribution). No account secrets or development team IDs are checked into the project. It does not install the app, publish a GitHub release or change Gatekeeper settings.

To install the notarized direct-download DMG, open it in Finder, drag ThermoBar.app to the Applications link, eject the image, and open ThermoBar. Alternatively, extract the ZIP in Finder and drag ThermoBar.app to Applications. The target architecture and minimum OS metadata are arm64 and macOS 13, but runtime sensor tests have only been performed on the M3 Max; other supported Apple Silicon machines must be tested independently and may show the macOS thermal state fallback. The app uses an undocumented, read-only AppleSMC interface and is not represented as Mac App Store-approved. Notarization is not App Review.

## Landing page

The static Cloudflare Workers site lives in `web/`. From an authorized Cloudflare account, use `./scripts/build-site.sh /path/to/verified/ThermoBar-1.5.1-macOS-arm64.zip /path/to/approved/ThermoBar-Promo-v3-Gemini.mp4 /path/to/verified/ThermoBar-1.5.1-macOS-arm64.dmg` and `wrangler deploy --config web/wrangler.json`. The builder rejects any archive not matching the verified release digest and keeps the distributed ZIP, DMG and promotional MP4 out of source control. The approved public demo video is copied only to the deployment output, never its private source project. The site publishes the original screenshots from `docs/screenshots/`; those are illustrative and show no real process data.

## License

ThermoBar’s original code and documentation are MIT licensed. Apple framework interfaces, Apple and macOS marks, OS UI system assets and other third-party material remain subject to their respective terms. The community iSMC sensor table is linked as a reference for the three observed sensor labels; its code is not bundled.

## 1.5.1 app icon

The native macOS icon is embedded as `Resources/ThermoBar.icns` in the app bundle. Regenerate its iconset with `./scripts/make-icon.sh` (Xcode Swift, sips and iconutil; no dependencies). Both the CLI build and Xcode archive embed the same icon. The public ZIP is independently notarized and tested after extraction.

## Verified direct-download disk image

The public 1.5.1 DMG contains the exact same signed, stapled app as the ZIP, plus an Applications link. The disk image was independently Developer ID signed, submitted with Apple notarytool, accepted, stapled, validated, and mounted read-only. Gatekeeper accepted both the image and its app. Download either format from [ThermoBar](https://thermobar.crabfish.dev/) and verify [SHA-256 checksums](https://thermobar.crabfish.dev/downloads/SHA256SUMS.txt). For future builds, use `scripts/package-dmg.sh` with a previously verified stapled app, existing Developer ID signing identity, and locally configured notarytool Keychain profile; never put account secrets in the repository.
