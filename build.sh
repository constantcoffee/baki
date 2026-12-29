#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
APP="baki.app"
bundle_id=io.github.constantcoffee.baki.preview
case "${1:-preview}" in
  preview) ;;
  local|release)
    APP="${2:?Provide a clean staging directory}/baki.app"
    [[ ! -e "$APP" ]] || { echo "App staging directory must be empty" >&2; exit 1; }
    bundle_id=io.github.constantcoffee.baki
    if [[ "$1" == local ]]; then bundle_id="$bundle_id.local"; fi
    ;;
  *) echo "Unknown build mode" >&2; exit 1 ;;
esac
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources" "${TMPDIR:-/tmp}/SubClockModules"
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
# Use the package sources directly so local builds need only Command Line Tools.
flags=(-O -target arm64-apple-macosx13.0 -module-cache-path "${TMPDIR:-/tmp}/SubClockModules")
xcrun swiftc "${flags[@]}" -emit-library -static -emit-module -module-name BakiCore \
  -emit-module-path "$tmp/BakiCore.swiftmodule" Packages/BakiCore/Sources/BakiCore/*.swift \
  -o "$tmp/libBakiCore.a"
xcrun swiftc "${flags[@]}" main.swift Almanac.swift Wordmark.swift -I "$tmp" \
  "$tmp/libBakiCore.a" -framework Cocoa -o "$APP/Contents/MacOS/baki"
cat > "$APP/Contents/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
<key>CFBundleExecutable</key><string>baki</string>
<key>CFBundleIdentifier</key><string>io.github.constantcoffee.baki.preview</string>
<key>CFBundleName</key><string>baki</string>
<key>CFBundlePackageType</key><string>APPL</string>
<key>CFBundleShortVersionString</key><string>0.4.0</string>
<key>CFBundleVersion</key><string>5</string>
<key>LSMinimumSystemVersion</key><string>13.0</string>
<key>CFBundleIconFile</key><string>baki</string>
<key>LSUIElement</key><true/>
<key>NSHighResolutionCapable</key><true/>
</dict></plist>
PLIST
xcrun swiftc Icon.swift Wordmark.swift -module-cache-path "${TMPDIR:-/tmp}/SubClockModules" -o "$tmp/icon"
mkdir "$tmp/baki.iconset"
"$tmp/icon" "$tmp/baki.iconset"
iconutil -c icns "$tmp/baki.iconset" -o "$APP/Contents/Resources/baki.icns"
plutil -replace CFBundleIdentifier -string "$bundle_id" "$APP/Contents/Info.plist"
if [[ "${1:-preview}" == release ]]; then
  codesign --force --options runtime --timestamp --sign "${BAKI_IDENTITY:?Set Developer ID Application identity}" "$APP"
else
  codesign --force --options runtime --sign - "$APP"
fi
codesign --verify --strict "$APP"
"$APP/Contents/MacOS/baki" --self-test
