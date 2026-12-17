# iCursor v0.2

A no-jailbreak iPad cursor theme editor and preview app.

## What v0.1 does
- Modern SwiftUI interface
- macOS-like, Windows-like, and classic cursor previews
- Import PNG, JPEG, and animated GIF assets (GIF frames play in the preview)\n- New UIKit Pointer Lab with a vector-path pointer active inside its own test view\n- Separate bitmap-theme preview and native pointer-interaction testing
- Adjust preview size and color
- Toggle preview shadow
- Edit hotspot coordinates in the editor model
- No App Groups entitlement
- No jailbreak requirement

## Important limitation
This version does **not** replace the iPadOS system-wide Bluetooth mouse pointer. Public iOS APIs do not provide a supported API for a third-party app to globally replace the system pointer. Hotd0g / worse_query integration and runtime injection are not included. The app distinguishes image previews from native UIKit pointer interaction. The Pointer Lab changes pointer styling only while the pointer is over its own view; it does not replace the system pointer elsewhere.

## Build on macOS with Xcode
1. Open `iCursor.xcodeproj`.
2. Select the `iCursor` scheme and an iPad device destination.
3. Set your signing Team in **Signing & Capabilities**.
4. Confirm that no App Groups capability is added.
5. Build or Archive.

Bundle ID: `com.icursor.app`  
Deployment target: iOS 16.0

## Build an unsigned IPA with the included script
Run from the project root on a Mac with Xcode installed:

```bash
chmod +x Scripts/build-unsigned-ipa.sh
./Scripts/build-unsigned-ipa.sh
```

Outputs:
- `Build/iCursor-Sideload-unsigned.ipa`
- `Build/iCursor-TrollStore-unsigned.tipa`

These are unsigned packages. The `.tipa` is a renamed IPA container, not a guarantee that TrollStore supports the target iPadOS version. TrollStore compatibility must be verified separately.

## GitHub Actions
Pushing a tag such as `v0.2.0` runs the macOS workflow, builds unsigned IPA/TIPA packages, and attaches them to a GitHub Release. The workflow requires no signing certificate or private key.

## Signing
- SideStore: import the unsigned IPA and sign it using your own supported signing method.
- Public certificate: signing depends on the certificate/profile entitlements and validity. This repository does not include certificates or provisioning profiles.
- TrollStore: only use on a device/iPadOS version supported by TrollStore.

## No private credentials
Never commit `.p12`, provisioning profiles, Apple account passwords, or certificate private keys to GitHub.

## v0.2 notes
- The native pointer test uses UIKit's `UIPointerInteraction` and vector `UIPointerShape.path`.
- The native test surface is app-scoped. Leaving that view returns control to the system's normal pointer behavior.
- Imported GIFs are decoded with ImageIO and animated in the in-app preview.
- Hotspot controls remain editor/preview metadata; UIKit's public pointer-shape API does not turn a PNG/GIF hotspot into a system pointer hotspot.
- This source update has not been compiled on an Xcode toolchain in this environment. Build and test on a Mac with Xcode before installing.

## LoadControl plugin releases
The v0.6 GitHub Release includes the latest `iCursorTweak-LoadControl.zip` build. Each main-branch release workflow run replaces that ZIP asset with the current plugin build.

## Release workflow repair
The verified ZIP is stored as ordered base64 chunks to avoid truncation by the GitHub file-transfer API. The workflow reassembles and validates the original ZIP before publishing.


<!-- LoadControl crash fix rebuild: 2026-12-17 - removed unsupported UIColorWell supportsAlpha setter -->
