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
rm -rf Build/Payload
mkdir -p Build/Payload
cp -R "$APP" Build/Payload/iCursor.app
(
  cd Build
  rm -f iCursor-Sideload-unsigned.ipa iCursor-TrollStore-unsigned.tipa
  /usr/bin/zip -qr iCursor-Sideload-unsigned.ipa Payload
  cp iCursor-Sideload-unsigned.ipa iCursor-TrollStore-unsigned.tipa
)
echo "Created unsigned packages in $ROOT/Build"
