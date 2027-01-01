#!/bin/bash
# Create a signed, independently notarized image from an already-notarized app.
# Use: NOTARY_PROFILE=<local Keychain profile> ./scripts/package-dmg.sh /path/ThermoBar.app /path/to/new-output-folder
set -euo pipefail
: "${NOTARY_PROFILE:?Set a locally configured notarytool profile name}"
app="${1:?Provide the signed stapled ThermoBar.app path}"
out="${2:?Provide a new output directory}"
[[ -d "$app" && ! -e "$out" ]] || { echo 'Invalid app or output directory already exists' >&2; exit 2; }
app="$(cd "$(dirname "$app")" && pwd)/$(basename "$app")"
[[ "$(/usr/libexec/PlistBuddy -c 'Print CFBundleIdentifier' "$app/Contents/Info.plist")" == dev.crabfish.thermobar ]] || { echo 'Not the ThermoBar app' >&2; exit 2; }
version=$(/usr/libexec/PlistBuddy -c 'Print CFBundleShortVersionString' "$app/Contents/Info.plist")
[[ "$version" =~ ^[0-9]+(\.[0-9]+){1,2}$ ]] || exit 2
/usr/bin/codesign --verify --strict --deep "$app"
/usr/bin/xcrun stapler validate "$app"
/usr/sbin/spctl --assess --type execute --verbose=4 "$app"
mkdir -p "$out"
out="$(cd "$out" && pwd)"
mkdir "$out/stage" "$out/mount"
/usr/bin/ditto "$app" "$out/stage/ThermoBar.app"
ln -s /Applications "$out/stage/Applications"
dmg="$out/ThermoBar-${version}-macOS-arm64.dmg"
/usr/bin/hdiutil create -fs HFS+ -volname ThermoBar -format UDZO -imagekey zlib-level=9 -srcfolder "$out/stage" "$dmg"
/usr/bin/codesign --sign "${DEVELOPER_IDENTITY:-Developer ID Application}" --timestamp "$dmg"
/usr/bin/xcrun notarytool submit "$dmg" --keychain-profile "$NOTARY_PROFILE" --wait --timeout 15m --output-format json > "$out/notary-result.json"
[[ "$(/usr/bin/plutil -extract status raw "$out/notary-result.json")" == Accepted ]] || { echo 'Notarization not accepted; do not distribute' >&2; exit 1; }
/usr/bin/xcrun stapler staple "$dmg"
/usr/bin/xcrun stapler validate "$dmg"
/usr/bin/codesign --verify --strict "$dmg"
/usr/sbin/spctl --assess --type open --context context:primary-signature --verbose=4 "$dmg"
/usr/bin/hdiutil verify "$dmg"
/usr/bin/hdiutil attach -readonly -nobrowse -mountpoint "$out/mount" "$dmg"
trap '/usr/bin/hdiutil detach "$out/mount"' EXIT
test "$(readlink "$out/mount/Applications")" = /Applications
/usr/bin/codesign --verify --strict --deep "$out/mount/ThermoBar.app"
/usr/bin/xcrun stapler validate "$out/mount/ThermoBar.app"
/usr/sbin/spctl --assess --type execute --verbose=4 "$out/mount/ThermoBar.app"
(cd "$out"; /usr/bin/shasum -a256 "$(basename "$dmg")" > SHA256SUMS.txt)
echo "Verified notarized image: $dmg"
