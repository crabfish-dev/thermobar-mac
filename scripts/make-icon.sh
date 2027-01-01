#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p Resources build/icon/ThermoBar.iconset
/usr/bin/swift scripts/make-icon.swift build/icon/ThermoBar-1024.png
for s in 16 32 128 256 512; do
  /usr/bin/sips -z "$s" "$s" build/icon/ThermoBar-1024.png --out "build/icon/ThermoBar.iconset/icon_${s}x${s}.png" >/dev/null
  d=$((s*2))
  /usr/bin/sips -z "$d" "$d" build/icon/ThermoBar-1024.png --out "build/icon/ThermoBar.iconset/icon_${s}x${s}@2x.png" >/dev/null
done
/usr/bin/iconutil -c icns build/icon/ThermoBar.iconset -o Resources/ThermoBar.icns
