# Current state
ThermoBar 1.5 is a working standalone local menu-bar application, built for arm64 macOS 13+ and verified on the owner's M3 Max (macOS 27.2.1).
- Installed at ~/Applications/ThermoBar.app, successfully launched.
- Read-only AppleSMC float keys Tp05, Tp0D and Tp0L return real Celsius samples. Maximum of those three is displayed; exact sensor positions are undocumented.
- Latest installed-binary smoke snapshot: Tp05 63.00°C, Tp0D 64.75°C, Tp0L 62.48°C, highest 64.75°C; ProcessInfo thermal state Nominal.
- 28 decoder, aggregation, polling-policy, CPU delta and thermometer-level checks passed, app bundle validated and ad-hoc signed.
- No privileges/root, drivers, remote telemetry, login startup or hardware writes.
- No claim of App Store or Gatekeeper distribution compatibility; unsupported/unavailable sensor reads fall back to the OS thermal categories. GUI user inspection and long-running battery benchmark not yet conducted.

- 1.1: nominal background polling every 30 seconds instead of 10 (six to two scheduled polls/minute), 10 seconds fair, 5 seconds serious/critical/menu open. Thermal changes and wake refresh immediately. Read-only SMC connection reused and closed on sleep/failure/exit; status updates only on change; menu details refreshed only when visible.
- Community P-core group labels on verified M3 Max only, raw keys retained.
- Installed-binary 1.1 verified real 64.87°C maximum, nominal thermal state, all three keys readable.

- 1.2: compact native menu thermometer animates from zero on opening and on fresh changed readings, honors reduced motion, stops when closed. Top three readable CPU contributors are sampled for 2 seconds once per menu opening, on a utility queue; no background process scans or GPU/physical heat attribution. Explicit matched process counts and timestamps.
- v1.1 initial measured 0.21 CPU seconds over one minute; subsequent two minutes 1.06 CPU seconds (~0.88% of one core, mixed user/menu activity not controlled). Neither establishes a measured idle reduction; scheduled nominal polling frequency reduced from six to two per minute.
- v1.2 runtime smoke snapshot verified all three sensors and actual per-process deltas (1,022 of 1,403 visible processes matched, 2.01 seconds; standalone CPU accounting rounded to 0.01 seconds). This does not measure GPU or a particular app’s temperature.

- 1.3: a compact 300×252 native popover with Overview, Sensors, and Activity. Overview opens by default; sensor keys and per-process readings are separated. CPU sampling runs only when entering or resampling Activity, and the thermometer animation runs only in Overview. 32 logic checks and 32 offscreen layout/state checks passed. Interactive live menu visibility remains unverified.

- 1.4: Overview Preview states… menu demonstrates all four thermal-state animations at explicitly illustrative readings, including distinct orange Serious and red Critical. Preview state only affects the Overview drawing and resets on return to live, tab change or close. Live sampling and the status item are unaffected; no hardware or OS-state overrides. 60 offscreen AppKit + 32 core checks passed. Interactive live popover appearance remains unverified.

- 1.5: removed the preview dropdown and override methods from the installed/release app. Separate compile-time demo harness renders six labeled 664×624 PNGs, plus a contact sheet; no desktop capture or genuine process data used. 55 release popover, 68 demo popover, and 32 core checks passed. Live UI interaction remains unverified.

- 1.5 distribution: native Xcode project, Developer ID Application signature (hardened runtime, timestamp, no entitlements), and Apple notarization verified. The stapled ZIP was unpacked independently; code signature, stapler ticket and Gatekeeper Notarized Developer ID assessment passed and its CLI sensor snapshot returned real readings on M3 Max. macOS 13+ arm64 metadata verified. No new public binary/tag published; compatibility with other Macs remains unverified. Local signed ZIP and SHA-256 are excluded from source control.

- 1.5 public distribution: https://thermobar.crabfish.dev/ deployed as a dedicated Cloudflare static-assets Worker, with a free MIT-licensed source repository, labeled genuine UI screenshots, installation/compatibility notes and the original notarized ZIP. Public HTTPS download independently matched the signed ZIP SHA-256 `b47dda493af98e9a1a8ff29c206a2add916eb639ea3038b7976b1028294f4b0e`; no Gatekeeper bypass or GitHub binary release. The approved 30-second promo is served to click-to-play video controls; public video bytes matched their local digest and browser playback started successfully. Desktop/mobile layout checks returned HTTP 200, no horizontal overflow, no broken images and no page JS errors. Sensor compatibility beyond the M3 Max remains unverified.

- 1.5.1: native macOS icon added from the original ThermoBar brand artwork; icon resource and Info.plist are included in both build workflows. New Developer ID archive notarized/stapled; ZIP independently unpacked, icon confirmed, signature/ticket/Gatekeeper and live sensor snapshot verified. A separate signed DMG is local-only: the enclosed app is notarized but the container currently lacks a separate notary ticket and Gatekeeper rejects the container, so it is not distributed.

- 1.5.1 DMG follow-through: separate notarization accepted, ticket stapled and validated; Gatekeeper accepted the image and nested app. Read-only mount confirmed the Applications link and matching native icon. Published alongside the verified ZIP; both share the exact notarized 1.5.1 app.
