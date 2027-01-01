#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
zip="${1:-build/distribution/ThermoBar-1.5.1-macOS-arm64.zip}"
expected=4eb3dbe30e3a889e55efa4488c2f6e84f9634782ed047de09333010bae3efe6b
actual=$(shasum -a 256 "$zip" | awk '{print $1}')
[[ "$actual" == "$expected" ]] || { echo 'The ZIP does not match the verified ThermoBar 1.5.1 release.' >&2; exit 1; }
mkdir -p build/website/images build/website/downloads
for f in index.html style.css favicon.svg _headers robots.txt 404.html; do cp "web/$f" "build/website/$f"; done
for img in nominal sensors activity; do cp "docs/screenshots/$img.png" "build/website/images/$img.png"; done
cp "$zip" build/website/downloads/ThermoBar-1.5.1-macOS-arm64.zip
printf '%s  %s\n' "$expected" ThermoBar-1.5.1-macOS-arm64.zip > build/website/downloads/SHA256SUMS.txt
# Only the approved final promo is supplied; no private project files are copied.
if [[ $# -lt 2 || ! -f "$2" ]]; then
    echo 'Supply the approved final promo MP4 as the second argument.' >&2
    exit 1
fi
mkdir -p build/website/media
cp "$2" build/website/media/ThermoBar-Promo-v3-Gemini.mp4
cp web/demo-poster.jpg build/website/images/demo-poster.jpg
printf 'Prepared verified website in build/website\n'
