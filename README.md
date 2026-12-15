# iCursor v0.1

A no-jailbreak iPad cursor theme editor and preview app.

## What v0.1 does
- Modern SwiftUI interface
- macOS-like, Windows-like, and classic cursor previews
- Import PNG, JPEG, and GIF image assets (GIF displays its first frame in v0.1)
- Adjust preview size and color
- Toggle preview shadow
- Edit hotspot coordinates in the editor model
- No App Groups entitlement
- No jailbreak requirement

## Important limitation
This version does **not** replace the iPadOS system-wide Bluetooth mouse pointer. Public iOS APIs do not provide a supported API for a third-party app to globally replace the system pointer. Hotd0g / worse_query integration and runtime injection are not included. The app explicitly labels its preview as preview-only.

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
Pushing a tag such as `v0.1.0` runs the macOS workflow, builds unsigned IPA/TIPA packages, and attaches them to a GitHub Release. The workflow requires no signing certificate or private key.

## Signing
- SideStore: import the unsigned IPA and sign it using your own supported signing method.
- Public certificate: signing depends on the certificate/profile entitlements and validity. This repository does not include certificates or provisioning profiles.
- TrollStore: only use on a device/iPadOS version supported by TrollStore.

## No private credentials
Never commit `.p12`, provisioning profiles, Apple account passwords, or certificate private keys to GitHub.
