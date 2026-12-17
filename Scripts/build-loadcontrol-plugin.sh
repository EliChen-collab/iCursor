#!/bin/bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
TWEAK_DIR="$ROOT/Tweak"
BUILD_DIR="$ROOT/Build"
STAGE_DIR="$BUILD_DIR/LoadControlPlugin"
THEOS="${THEOS:-$HOME/theos}"

if [[ ! -f "$THEOS/makefiles/common.mk" ]]; then
  echo "Theos not found. Set THEOS or install it at ~/theos." >&2
  exit 1
fi
if ! command -v xcrun >/dev/null 2>&1 || ! command -v lipo >/dev/null 2>&1; then
  echo "Xcode command-line tools (including lipo) are required." >&2
  exit 1
fi

export THEOS
make -C "$TWEAK_DIR" clean
make -C "$TWEAK_DIR" FINALPACKAGE=1 TARGET_CODESIGN=/usr/bin/codesign TARGET_CODESIGN_FLAGS="--force --sign -"

DYLIB="$TWEAK_DIR/.theos/obj/iCursorTweak.dylib"
test -s "$DYLIB"
lipo "$DYLIB" -verify_arch arm64 arm64e

mkdir -p "$STAGE_DIR"
cp "$DYLIB" "$STAGE_DIR/iCursorTweak.dylib"
cat > "$STAGE_DIR/README.txt" <<'EOF'
iCursorTweak - LoadControl plugin

Import iCursorTweak.dylib (or this ZIP) into LCSign as a plugin.
Choose LoadControl as the injection target, not the main executable.
Sign/install the modified app, then enable the plugin in LoadControl and
relaunch the target app. Test one app at a time and keep a clean IPA backup.

The injected app window receives a draggable floating iCursor button. Tap it to open
or close the panel and change cursor style, size, any color with the native iOS color picker, and shadow. Holding the pointer button gently scales the cursor down; releasing restores its original size. The feedback is a simple scale animation with no ripple or extra effects.
The tweak uses app-scoped UIKit pointer interactions; compatibility varies by
app and iPadOS version. The dylib contains arm64 and arm64e slices. LCSign
must sign it as part of the target app before installation. Custom image import,
click animation and controller-to-target settings sync are not included yet.
EOF

cp "$STAGE_DIR/iCursorTweak.dylib" "$BUILD_DIR/iCursorTweak-LoadControl.dylib"
rm -f "$BUILD_DIR/iCursorTweak-LoadControl.zip"
(
  cd "$STAGE_DIR"
  /usr/bin/zip -q -X "$BUILD_DIR/iCursorTweak-LoadControl.zip" iCursorTweak.dylib README.txt
)

unzip -t "$BUILD_DIR/iCursorTweak-LoadControl.zip" >/dev/null
rm -rf "$STAGE_DIR"
lipo "$BUILD_DIR/iCursorTweak-LoadControl.dylib" -verify_arch arm64 arm64e
echo "Created LoadControl plugin artifacts:"
echo "  $BUILD_DIR/iCursorTweak-LoadControl.dylib"
echo "  $BUILD_DIR/iCursorTweak-LoadControl.zip"
