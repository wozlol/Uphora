#!/bin/bash
# Builds the installer: build/Uphora-<version>.dmg
# With a "Developer ID Application" certificate in the keychain it also signs, notarizes and staples.
# Notarizing needs a saved profile once: xcrun notarytool store-credentials uphora-notary
set -e
cd "$(dirname "$0")"
VERSION=$(/usr/libexec/PlistBuddy -c "Print CFBundleShortVersionString" Info.plist)
export OUT=${OUT:-build}
APP=$OUT/Uphora.app
DMG=$OUT/Uphora-$VERSION.dmg
IDENTITY=$(security find-identity -v -p codesigning | grep -o '"Developer ID Application: [^"]*"' | head -1 | tr -d '"')
step() { echo "==> $1"; }

step "Building Uphora $VERSION"
./build.sh

if [ -n "$IDENTITY" ]; then
    step "Signing with $IDENTITY"
    codesign --force --options runtime --timestamp --sign "$IDENTITY" $APP
else
    echo "    No Developer ID certificate found. The app is signed ad hoc and will not be notarized."
fi

step "Drawing the installer background"
swift icon/make_dmg_background.swift $OUT/dmg-bg.png $OUT/dmg-bg@2x.png
tiffutil -cathidpicheck $OUT/dmg-bg.png $OUT/dmg-bg@2x.png -out $OUT/dmg-bg.tiff >/dev/null

if [ ! -x .venv-release/bin/dmgbuild ]; then
    step "Installing the disk image tool (one time)"
    python3 -m venv .venv-release
    .venv-release/bin/pip install --quiet dmgbuild==2.0.0
fi

step "Making $DMG"
rm -f "$DMG"
.venv-release/bin/dmgbuild -s dmg-settings.py -D app=$APP -D background=$OUT/dmg-bg.tiff "Uphora $VERSION" "$DMG"

if [ -n "$IDENTITY" ]; then
    step "Signing the disk image"
    codesign --force --timestamp --sign "$IDENTITY" "$DMG"
    step "Sending to Apple for notarization (usually 1 to 5 minutes)"
    xcrun notarytool submit "$DMG" --keychain-profile uphora-notary --wait
    step "Stapling the notarization ticket"
    xcrun stapler staple "$DMG"
    spctl -a -t open --context context:primary-signature -v "$DMG"
fi

step "Checksum"
shasum -a 256 "$DMG" | tee "$DMG.sha256"
step "Done: $DMG"
