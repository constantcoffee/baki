#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
APP="SubClock Native.app"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources" "${TMPDIR:-/tmp}/SubClockModules"
xcrun swiftc main.swift -O -target arm64-apple-macosx13.0 -module-cache-path "${TMPDIR:-/tmp}/SubClockModules" -framework Cocoa -o "$APP/Contents/MacOS/SubClockNative"
cat > "$APP/Contents/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
<key>CFBundleExecutable</key><string>SubClockNative</string>
<key>CFBundleIdentifier</key><string>io.github.constantcoffee.baki.preview</string>
<key>CFBundleName</key><string>SubClock Native</string>
<key>CFBundlePackageType</key><string>APPL</string>
<key>CFBundleShortVersionString</key><string>2.0</string>
<key>CFBundleVersion</key><string>2</string>
<key>LSMinimumSystemVersion</key><string>13.0</string>
<key>LSUIElement</key><true/>
<key>NSHighResolutionCapable</key><true/>
</dict></plist>
PLIST
codesign --force --sign - "$APP"
"$APP/Contents/MacOS/SubClockNative" --self-test
