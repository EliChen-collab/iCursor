# iCursor Tweak (foundation)

This directory contains the first-stage Theos/rootless project for a future system-level iCursor component.

## Current status

- Theos rootless package scaffold is present.
- Initial injection filter is restricted to SpringBoard.
- A Darwin notification name and configuration-key contract are defined.
- The tweak currently logs its load and listens for a configuration-change notification.
- **No system pointer is modified yet.** No private pointer classes/selectors are hooked.
- The iCursor Controller app does not yet write this configuration domain. A supported cross-process storage/entitlement design must be validated before connecting it.

## Build

Requires Theos and an iOS SDK/toolchain:

```sh
cd Tweak
make package
```

The output package is a rootless Debian package under `.theos/obj/` or `.theos/packages/`, depending on the Theos version.

## Why SpringBoard only for now?

Injecting a new library into every application is a separate system capability and can destabilize processes. The initial filter intentionally limits the smoke-test target. Additional app processes must only be enabled after the injection environment and pointer integration points are confirmed on the exact OS build.

## Next engineering steps

1. Verify the supported injection/bootstrap environment on the target iPadOS build.
2. Identify the public pointer interaction surface and the responsible process(es) without assuming private APIs.
3. Implement pointer rendering/tracking behind a feature flag.
4. Validate a shared configuration transport and connect the Controller UI.
5. Expand injection targets only after stability testing.
