#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"

swift build -c release

APP=build/WordBar.app
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp .build/release/WordBar "$APP/Contents/MacOS/"
cp Info.plist "$APP/Contents/"
VERSION="$(tr -d '[:space:]' < VERSION)"
/usr/libexec/PlistBuddy -c "Set :CFBundleShortVersionString $VERSION" "$APP/Contents/Info.plist"
/usr/libexec/PlistBuddy -c "Set :CFBundleVersion $VERSION" "$APP/Contents/Info.plist"
IDENTITY="-"
if security find-identity -v -p codesigning 2>/dev/null | grep -q "WordBar Local Signing"; then
    IDENTITY="WordBar Local Signing"
fi
codesign --force --sign "$IDENTITY" "$APP"
echo "Built $APP"

if [[ "${1:-}" == "--install" ]]; then
    pkill -x WordBar || true
    rm -rf /Applications/WordBar.app
    cp -R "$APP" /Applications/
    open /Applications/WordBar.app
    echo "Installed to /Applications/WordBar.app"
fi
