#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p build docs/screenshots
/usr/bin/clang -DTHERMOBAR_DEMO=1 -fobjc-arc -O2 -framework AppKit -framework QuartzCore Tests/ReleaseScreenshots.m Sources/ThermometerView.m Sources/PopoverController.m -o build/ReleaseScreenshots
build/ReleaseScreenshots docs/screenshots
