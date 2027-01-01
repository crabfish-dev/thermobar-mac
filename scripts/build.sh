#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p build/ThermoBar.app/Contents/MacOS
/usr/bin/clang -fobjc-arc -O2 -Wall -Wextra -Wno-unused-parameter -Wno-nullability-completeness -target arm64-apple-macos13.0 -framework AppKit -framework IOKit -framework QuartzCore Sources/main.m Sources/SMCTemperature.m Sources/CPUActivity.m Sources/ThermometerView.m Sources/PopoverController.m -o build/ThermoBar.app/Contents/MacOS/ThermoBar
cp Info.plist build/ThermoBar.app/Contents/Info.plist
mkdir -p build/ThermoBar.app/Contents/Resources
cp Resources/ThermoBar.icns build/ThermoBar.app/Contents/Resources/
/usr/bin/plutil -lint build/ThermoBar.app/Contents/Info.plist
/usr/bin/codesign --force --sign - build/ThermoBar.app
/usr/bin/codesign --verify --strict --verbose=1 build/ThermoBar.app
