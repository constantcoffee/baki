# Building a baki disk image

Use an Apple silicon Mac with the Xcode Command Line Tools and Python 3.12. Run these commands from the repository root. The Python packages are only needed on the build Mac.

```sh
python3 -m venv .build/dmg-env
.build/dmg-env/bin/python -m pip install -r packaging/requirements.txt
bash packaging/dmg.sh local
```

## Local install rehearsal

Open the file ending in `-local.dmg` in `dist/`. Quit any running baki preview first. Drag baki onto Applications, eject the disk and open baki from Applications. Look in the menu bar. If an installed copy already exists, move the test copy to a separate folder instead of replacing it.

This local image contains an ad hoc signed app for use on the build Mac. Do not publish it. It cannot reproduce Gatekeeper’s checks for a downloaded, notarized release. The preview, local rehearsal and distribution builds use distinct preferences domains. They all use the filename baki.app.

## Public release

Review the marketing version and build number in build.sh, confirm the permanent bundle identifier `io.github.constantcoffee.baki`, and test from a clean checkout. Install a Developer ID Application identity including its private key in the signing Mac’s keychain. Configure a notarytool keychain profile interactively. Keep secrets out of the repository.

```sh
xcrun notarytool store-credentials baki-notary
export BAKI_NOTARY_PROFILE=baki-notary
export BAKI_IDENTITY='Developer ID Application: Your Name (TEAMID)'
bash packaging/dmg.sh release
```

Release mode signs the hardened app and disk image with timestamps, submits the DMG to Apple, waits for notarization, staples the ticket and verifies it. It does not publish to GitHub. Check the command succeeds before using the output. A failed build may leave a previous artifact in dist.

Verify the checksum from dist using `shasum -a 256 -c filename.dmg.sha256` with the actual checksum filename. Before announcing a release, test a browser download with quarantine intact on a second Mac, including the oldest supported macOS version. Verify a Finder copy, first launch, appearance and settings persistence, quit, relaunch and replacement of a previous version. Publish only the verified release DMG and matching checksum.

See [Apple’s packaging guide](https://developer.apple.com/documentation/xcode/packaging-mac-software-for-distribution) and [notarization guide](https://developer.apple.com/documentation/security/notarizing-macos-software-before-distribution).

## Artwork checks

The app and mounted volume share the icon generated from the same বাকি outlines as the panel in Wordmark.swift. Keep the seven marks legible at Finder size. The smallest representations omit them. Use iconutil to inspect the compiled icon set at native scale, including 16 and 32 points. Keep the installer at 128-point icons for the 128 and 256 pixel representations.

Paper.swift draws both background scales. The five rows of 73 stitches represent a common year. Keep the band at the top and check the mounted image with Finder’s path and status bars visible. The app and Applications link must stay separate and readable. Verify the copied app after ejecting. Never add Finder metadata to the signed app to hide its extension.
