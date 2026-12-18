#!/bin/bash
set -e
cd "$(dirname "$0")"
OUT=${OUT:-build}
APP=$OUT/Uphora.app
rm -rf "$APP"
mkdir -p $APP/Contents/MacOS $APP/Contents/Resources
swiftc -O -module-name Uphora -o "$APP"/Contents/MacOS/Uphora Sources/*.swift
cp icon/AppIcon.icns "$APP"/Contents/Resources/AppIcon.icns
cp Resources/* "$APP"/Contents/Resources/
cp Info.plist "$APP"/Contents/Info.plist
codesign --force --sign - "$APP"
echo "Built $APP"

# ./build.sh --install also replaces /Applications/Uphora.app, so the Mac has one copy for default apps.
if [ "$1" = "--install" ]; then
    LSREG=/System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister
    rm -rf /Applications/Uphora.app
    cp -R "$APP" /Applications/Uphora.app
    $LSREG -f /Applications/Uphora.app
    $LSREG -u "$PWD/$APP" 2>/dev/null || true
    echo "Installed /Applications/Uphora.app"
fi
