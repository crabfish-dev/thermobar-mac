#!/bin/bash
# Build, upload to Apple notarization, export, staple and verify a local ZIP.
# Xcode must already be signed in to the intended Apple Developer account.
# Use: DEVELOPMENT_TEAM=<team ID> ./scripts/distribute.sh
# This script never publishes a GitHub release or touches an installed app.
set -euo pipefail
cd "$(dirname "$0")/.."
: "${DEVELOPMENT_TEAM:?Set DEVELOPMENT_TEAM to the intended Developer ID team 10-character ID}"
[[ "$DEVELOPMENT_TEAM" =~ ^[A-Z0-9]{10}$ ]] || { echo 'Invalid team ID' >&2; exit 2; }
version="$(/usr/libexec/PlistBuddy -c 'Print :CFBundleShortVersionString' Info.plist)"
[[ "$version" =~ ^[0-9]+(\.[0-9]+){1,2}$ ]] || { echo 'Invalid release version' >&2; exit 2; }
mkdir -p build/distributions
out="$(/usr/bin/mktemp -d "$PWD/build/distributions/ThermoBar-${version}-XXXXXXXX")"
archive="$out/ThermoBar.xcarchive"
cert="Developer ID Application"
/usr/bin/xcodebuild -project ThermoBar.xcodeproj -scheme ThermoBar -configuration Release \
  -destination 'generic/platform=macOS' -archivePath "$archive" \
  CODE_SIGN_STYLE=Manual CODE_SIGN_IDENTITY="$cert" DEVELOPMENT_TEAM="$DEVELOPMENT_TEAM" \
  -jobs 2 archive
/usr/bin/codesign --verify --strict --deep --verbose=2 "$archive/Products/Applications/ThermoBar.app"
make_options() {
  local destination="$1" path="$2"
  /usr/bin/plutil -create xml1 "$path"
  /usr/bin/plutil -insert method -string developer-id "$path"
  /usr/bin/plutil -insert destination -string "$destination" "$path"
  /usr/bin/plutil -insert teamID -string "$DEVELOPMENT_TEAM" "$path"
  /usr/bin/plutil -insert signingStyle -string manual "$path"
  /usr/bin/plutil -insert signingCertificate -string "$cert" "$path"
  /usr/bin/plutil -insert manageAppVersionAndBuildNumber -bool NO "$path"
}
make_options upload "$out/UploadOptions.plist"
make_options export "$out/ExportOptions.plist"
/usr/bin/xcodebuild -exportArchive -archivePath "$archive" -exportPath "$out/notary-upload" -exportOptionsPlist "$out/UploadOptions.plist"
/usr/bin/xcodebuild -exportArchive -archivePath "$archive" -exportPath "$out/export" -exportOptionsPlist "$out/ExportOptions.plist"
app="$out/export/ThermoBar.app"
# Notary processing can be asynchronous. Do not package an unstapled release.
for ((attempt=1; attempt<=18; attempt++)); do
  if /usr/bin/xcrun stapler staple "$app"; then break; fi
  if ((attempt==18)); then
    echo "Notary ticket not available. Check Xcode Organizer; archive preserved at $archive" >&2
    exit 1
  fi
  /bin/sleep 10
done
/usr/bin/xcrun stapler validate "$app"
/usr/bin/codesign --verify --strict --deep --verbose=2 "$app"
/usr/sbin/spctl --assess --type execute --verbose=4 "$app"
zip="$out/ThermoBar-${version}-macOS-arm64.zip"
/usr/bin/ditto -c -k --sequesterRsrc --keepParent "$app" "$zip"
mkdir "$out/verify"
/usr/bin/ditto -x -k "$zip" "$out/verify"
/usr/bin/codesign --verify --strict --deep --verbose=2 "$out/verify/ThermoBar.app"
/usr/bin/xcrun stapler validate "$out/verify/ThermoBar.app"
/usr/sbin/spctl --assess --type execute --verbose=4 "$out/verify/ThermoBar.app"
(cd "$out"; /usr/bin/shasum -a 256 "$(basename "$zip")" > SHA256SUMS.txt)
echo "Verified local direct-download ZIP: $zip"
