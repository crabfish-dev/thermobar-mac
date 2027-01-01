# Current state
ThermoBar 1.1 is a working standalone local menu-bar application, built for arm64 macOS 13+ and verified on the owner's M3 Max (macOS 27.2.1).
- Installed at ~/Applications/ThermoBar.app, successfully launched.
- Read-only AppleSMC float keys Tp05, Tp0D and Tp0L return real Celsius samples. Maximum of those three is displayed; exact sensor positions are undocumented.
- Latest installed-binary smoke snapshot: Tp05 63.00°C, Tp0D 64.75°C, Tp0L 62.48°C, highest 64.75°C; ProcessInfo thermal state Nominal.
- 19 decoder, aggregation and polling-policy checks passed, app bundle validated and ad-hoc signed.
- No privileges/root, drivers, remote telemetry, login startup or hardware writes.
- No claim of App Store or Gatekeeper distribution compatibility; unsupported/unavailable sensor reads fall back to the OS thermal categories. GUI user inspection and long-running battery benchmark not yet conducted.

- 1.1: nominal background polling every 30 seconds instead of 10 (six to two scheduled polls/minute), 10 seconds fair, 5 seconds serious/critical/menu open. Thermal changes and wake refresh immediately. Read-only SMC connection reused and closed on sleep/failure/exit; status updates only on change; menu details refreshed only when visible.
- Community P-core group labels on verified M3 Max only, raw keys retained.
- Installed-binary 1.1 verified real 64.87°C maximum, nominal thermal state, all three keys readable.
