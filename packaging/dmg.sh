#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
mode="${1:-local}"
case "$mode" in
  local) suffix="-local" ;;
  release)
    : "${BAKI_IDENTITY:?Set your Developer ID Application certificate name}"
    : "${BAKI_NOTARY_PROFILE:?Set the notarytool Keychain profile name}"
    [[ "$BAKI_IDENTITY" == "Developer ID Application: "* ]] || exit 1
    suffix="" ;;
  *) echo "Usage: bash packaging/dmg.sh [local|release]" >&2; exit 2 ;;
esac
builder=.build/dmg-env/bin/dmgbuild
[[ -x "$builder" ]] || { echo "Install the packaging tools per packaging/README.md" >&2; exit 1; }
mkdir -p .build dist
stage=$(mktemp -d "$PWD/.build/package.XXXXXXXX")
mounted=false
cleanup() {
  if [[ "$mounted" == true ]]; then
    hdiutil detach "$stage/volume" || return 1
  fi
  rm -rf "$stage"
}
trap cleanup EXIT
bash build.sh "$mode" "$stage"
app="$stage/baki.app"
version=$(plutil -extract CFBundleShortVersionString raw "$app/Contents/Info.plist")
name="baki-$version-arm64$suffix.dmg"
image="$stage/$name"
xcrun swiftc packaging/Paper.swift -module-cache-path "$PWD/.build/modules" -o "$stage/paper"
"$stage/paper" "$stage"
"$builder" -s packaging/layout.py -D "stage=$stage" "baki · $version$suffix" "$image"
# Verify a copy made from the actual disk image before any upload.
mkdir "$stage/volume" "$stage/installed"
hdiutil attach -readonly -nobrowse -mountpoint "$stage/volume" "$image"
mounted=true
[[ "$(readlink "$stage/volume/Applications")" == /Applications ]]
ditto "$stage/volume/baki.app" "$stage/installed/baki.app"
hdiutil detach "$stage/volume"
mounted=false
codesign --verify --strict "$stage/installed/baki.app"
"$stage/installed/baki.app/Contents/MacOS/baki" --self-test
if [[ "$mode" == release ]]; then
  codesign --timestamp --sign "$BAKI_IDENTITY" "$image"
  codesign --verify --strict "$image"
  xcrun notarytool submit "$image" --keychain-profile "$BAKI_NOTARY_PROFILE" --wait
  xcrun stapler staple "$image"
  xcrun stapler validate "$image"
  spctl --assess --type open --context context:primary-signature --verbose "$image"
fi
hdiutil verify "$image"
mv "$image" "dist/$name"
(cd dist && shasum -a 256 "$name" > "$name.sha256")
echo "Created dist/$name"
