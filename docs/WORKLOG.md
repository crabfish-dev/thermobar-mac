# Worklog
## 2027-01-01 07:42 IST
Created ThermoBar as an independent repo in Documents/elvi/thermobar. Confirmed AppleSPU/HID sensor services exist but return no temperature events. Independently probed read-only AppleSMC interface, obtained valid float readings from specific Tp keys without elevated OS credentials, implemented range/type/length validation and official thermal-state fallback. Built arm64 app, passed all 13 decoding and aggregation checks, installed ad-hoc signed local app, captured live installed-binary reading and confirmed running menu-bar process. No production FishEye app changes.

## 2027-01-01 07:50 IST
Adaptive low-wakeup polling, sleep/wake lifecycle, cached read-only sensor connection, reusable menu rows, conditional status updates, and community M3 Max P-core group labels. Built and installed v1.1; 19 checks passed. Initial installed measurement 64.87°C/Nominal. Existing v1.0 consumed 0.16 CPU seconds over 60 seconds (0.267% of one core); first minute after updated launch consumed 0.21 CPU seconds, so actual CPU improvement remains unproven pending steady measurement. No other app affected.

## 2027-01-01 07:55 IST
Added event-only two-snapshot per-process activity sampling using libproc and PID start-time validation; calibrated Apple Silicon absolute timestamps against thread CPU seconds (timebase 125/3), tested percentage/delta guards, and verified the live sample with real process names and coverage. Added compact AppKit thermometer with bounded layer animation and reduced-motion support. No background enumeration or continuous animation, no root, no GPU or per-app thermal attribution. 28 tests passed. v1.1 measured CPU time was not reliably lower during mixed interactive activity; lower nominal wake frequency is confirmed by policy tests, not a measured battery claim.

## 2027-01-01 — 1.3
Replaced the crowded menu with a compact three-tab native popover. Enlarged the temperature display, retained the bounded thermometer animation, separated raw sensor keys and CPU activity, gated CPU samples on Activity only, and preserved adaptive sensor polling. Added offscreen AppKit state, data and layout checks; all 64 checks passed.

## 2027-01-01 — 1.4
Added isolated, labeled thermal-state animation previews from the Overview header. Four sample readings are illustrative, not thresholds; no warming, stress workload, or system override. Live sensor/OS values continue refreshing during previews, and resume on exit, tab change or close. Serious and Critical use distinct orange and red state colors. 92 checks passed.

## 2027-01-01 — 1.5
Removed the interactive simulated state control from release builds; test-only compile flag enables a separate offscreen native screenshot harness. Generated release assets for Nominal, Fair, Serious, Critical, Sensors and Activity with illustrative data and reviewed each image. Release and demo tests remain independently exercised (155 total checks).

- 2027-01-01: Added reproducible native Xcode project and local Developer ID / notarization ZIP pipeline. Built signed hardened archive, uploaded with existing Xcode account, exported, stapled, verified signature/Gatekeeper, re-unpacked and tested the ZIP on the M3 Max. No public binary release or installed app change.

- 2027-01-01: Open-source MIT licensing and public static landing page added. Published to dedicated Cloudflare Worker custom domain thermobar.crabfish.dev, validated public signed ZIP/checksum and approved promotional video. No private process data, credentials, dependencies, new paid services or additional domains were published. All 155 app regression checks passed. Build artifacts (ZIP and full video) remain outside Git history.

- 2027-01-01: Created vector-derived native icon set and version 1.5.1; notarized with Xcode, verified ZIP, built/verified local DMG with Applications link. DMG container needs separate notarization; no public DMG link until accepted by Gatekeeper. Updated public landing ZIP link/checksum.

- 2027-01-01: Completed separate Apple notarization for the icon-equipped 1.5.1 DMG using an owner-configured Keychain profile. Stapled, verified disk image checksum and Gatekeeper, mounted read-only, checked nested app ticket/signature/icon, then updated existing site download options and checksums.
