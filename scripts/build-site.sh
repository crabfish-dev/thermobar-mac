#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
zip="${1:-build/distribution/ThermoBar-1.5-macOS-arm64.zip}"
expected=b47dda493af98e9a1a8ff29c206a2add916eb639ea3038b7976b1028294f4b0e
actual=$(shasum -a 256 "$zip" | awk '{print $1}')
[[ "$actual" == "$expected" ]] || { echo 'The ZIP does not match the verified ThermoBar 1.5 release.' >&2; exit 1; }
mkdir -p build/website/images build/website/downloads
for f in index.html style.css favicon.svg _headers robots.txt 404.html; do cp "web/$f" "build/website/$f"; done
for img in nominal sensors activity; do cp "docs/screenshots/$img.png" "build/website/images/$img.png"; done
cp "$zip" build/website/downloads/ThermoBar-1.5-macOS-arm64.zip
printf '%s  %s\n' "$expected" ThermoBar-1.5-macOS-arm64.zip > build/website/downloads/SHA256SUMS.txt
# Only the approved final promo is supplied; no private project files are copied.
if [[ $# -lt 2 || ! -f "$2" ]]; then
    echo 'Supply the approved final promo MP4 as the second argument.' >&2
    exit 1
fi
mkdir -p build/website/media
cp "$2" build/website/media/ThermoBar-Promo-v3-Gemini.mp4
cp web/demo-poster.jpg build/website/images/demo-poster.jpg
printf 'Prepared verified website in build/website\n'
