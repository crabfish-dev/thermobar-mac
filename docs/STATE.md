# Current state
ThermoBar 1.0 is a working standalone local menu-bar application, built for arm64 macOS 13+ and verified on the owner's M3 Max (macOS 27.2.1).
- Installed at ~/Applications/ThermoBar.app, successfully launched.
- Read-only AppleSMC float keys Tp05, Tp0D and Tp0L return real Celsius samples. Maximum of those three is displayed; exact sensor positions are undocumented.
- Latest installed-binary smoke snapshot: Tp05 63.00°C, Tp0D 64.75°C, Tp0L 62.48°C, highest 64.75°C; ProcessInfo thermal state Nominal.
- 13 decoder and aggregation checks passed, app bundle validated and ad-hoc signed.
- No privileges/root, drivers, remote telemetry, login startup or hardware writes.
- No claim of App Store or Gatekeeper distribution compatibility; unsupported/unavailable sensor reads fall back to the OS thermal categories. GUI user inspection and long-running battery benchmark not yet conducted.
