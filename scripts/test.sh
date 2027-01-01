#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p build
/usr/bin/clang -fobjc-arc -O2 -framework Foundation -framework IOKit Tests/TemperatureTests.m Sources/SMCTemperature.m -o build/TemperatureTests
build/TemperatureTests
build/ThermoBar.app/Contents/MacOS/ThermoBar --snapshot
