#!/bin/bash
# Builds "dist/Humanizer 人话.app" (Apple silicon + Intel). Needs the Xcode command line tools.
set -euo pipefail
cd "$(dirname "$0")"
python3 build.py

TMP="$(mktemp -d)"; trap 'rm -rf "$TMP"' EXIT
APP="$TMP/Humanizer 人话.app"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources/web"

swiftc -O -target arm64-apple-macos12.0 mac/main.swift -o "$TMP/arm64"
swiftc -O -target x86_64-apple-macos12.0 mac/main.swift -o "$TMP/x86_64"
lipo -create "$TMP/arm64" "$TMP/x86_64" -output "$APP/Contents/MacOS/Humanizer"

cp mac/Info.plist "$APP/Contents/"
printf 'APPL????' > "$APP/Contents/PkgInfo"
cp mac/AppIcon.icns "$APP/Contents/Resources/"
cp dist/index.html "$APP/Contents/Resources/web/"
cp THIRD-PARTY-LICENSES.txt LICENSE "$APP/Contents/Resources/"

# signed in a scratch folder: a synced folder adds file attributes that codesign refuses
xattr -cr "$APP"
codesign --force --sign - --options runtime --timestamp=none "$APP"
rm -rf "dist/Humanizer 人话.app"
ditto "$APP" "dist/Humanizer 人话.app"
echo "built dist/Humanizer 人话.app ($(lipo -archs "dist/Humanizer 人话.app/Contents/MacOS/Humanizer"))"
