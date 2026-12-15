#!/bin/bash
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"
mkdir -p Build
xcodebuild \
  -project iCursor.xcodeproj \
  -scheme iCursor \
  -configuration Release \
  -sdk iphoneos \
  -destination 'generic/platform=iOS' \
  -derivedDataPath Build/DerivedData \
  CODE_SIGNING_ALLOWED=NO \
  CODE_SIGNING_REQUIRED=NO \
  CODE_SIGN_IDENTITY="" \
  build
APP="Build/DerivedData/Build/Products/Release-iphoneos/iCursor.app"
test -d "$APP"
PLIST="$APP/Info.plist"
test -f "$PLIST"
BUNDLE_ID=$(/usr/libexec/PlistBuddy -c 'Print :CFBundleIdentifier' "$PLIST")
EXECUTABLE=$(/usr/libexec/PlistBuddy -c 'Print :CFBundleExecutable' "$PLIST")
VERSION=$(/usr/libexec/PlistBuddy -c 'Print :CFBundleShortVersionString' "$PLIST")
BUILD_NUMBER=$(/usr/libexec/PlistBuddy -c 'Print :CFBundleVersion' "$PLIST")
test "$BUNDLE_ID" = "com.icursor.app"
test "$EXECUTABLE" = "iCursor"
test -f "$APP/$EXECUTABLE"
test "$VERSION" = "0.5"
test "$BUILD_NUMBER" = "5"
echo "Validated app bundle: $BUNDLE_ID ($VERSION/$BUILD_NUMBER), executable=$EXECUTABLE"
rm -rf Build/Payload
mkdir -p Build/Payload
cp -R "$APP" Build/Payload/iCursor.app
(
  cd Build
  rm -f iCursor-Sideload-unsigned.ipa iCursor-TrollStore-unsigned.tipa
  /usr/bin/zip -qr iCursor-Sideload-unsigned.ipa Payload
  cp iCursor-Sideload-unsigned.ipa iCursor-TrollStore-unsigned.tipa
)
echo "Created iCursor v0.5 unsigned packages in $ROOT/Build"
