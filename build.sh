#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
APP="baki.app"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources" "${TMPDIR:-/tmp}/SubClockModules"
xcrun swiftc main.swift Almanac.swift -O -target arm64-apple-macosx13.0 -module-cache-path "${TMPDIR:-/tmp}/SubClockModules" -framework Cocoa -o "$APP/Contents/MacOS/baki"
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
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
xcrun swiftc Icon.swift -module-cache-path "${TMPDIR:-/tmp}/SubClockModules" -o "$tmp/icon"
"$tmp/icon" "$APP/Contents/Resources/baki.icns"
codesign --force --sign - "$APP"
"$APP/Contents/MacOS/baki" --self-test
