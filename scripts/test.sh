#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p build
/usr/bin/clang -fobjc-arc -O2 -framework AppKit -framework QuartzCore -framework IOKit Tests/TemperatureTests.m Sources/SMCTemperature.m Sources/CPUActivity.m Sources/ThermometerView.m -o build/TemperatureTests
build/TemperatureTests
build/ThermoBar.app/Contents/MacOS/ThermoBar --snapshot
