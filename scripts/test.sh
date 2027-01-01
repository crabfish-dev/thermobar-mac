#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p build
/usr/bin/clang -fobjc-arc -O2 -framework AppKit -framework QuartzCore -framework IOKit Tests/TemperatureTests.m Sources/SMCTemperature.m Sources/CPUActivity.m Sources/ThermometerView.m -o build/TemperatureTests
/usr/bin/clang -fobjc-arc -O2 -framework AppKit -framework QuartzCore Tests/PopoverTests.m Sources/ThermometerView.m Sources/PopoverController.m -o build/PopoverTests
build/PopoverTests
/usr/bin/clang -DTHERMOBAR_DEMO=1 -fobjc-arc -O2 -framework AppKit -framework QuartzCore Tests/PopoverTests.m Sources/ThermometerView.m Sources/PopoverController.m -o build/PopoverDemoTests
build/PopoverDemoTests
build/TemperatureTests
build/ThermoBar.app/Contents/MacOS/ThermoBar --snapshot
