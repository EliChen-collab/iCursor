# iCursor Tweak 0.1.0 — local development build

- Package: `com.icursor.tweak`
- Architecture: rootless `iphoneos-arm64` package containing arm64 and arm64e Mach-O slices.
- Built locally on macOS 15.7.7 with Xcode 16.0 and Theos (commit `cdc3404953920f96877a4701ed083f64616d7d4c`).
- Signing: ad-hoc signature via Apple's `codesign` because `ldid` is not installed on this Mac. The resulting Mach-O signature was verified locally.
- Package compression: gzip.

## Important limitations

This is a **development foundation/scaffold**, not a working system-wide cursor replacement. The current tweak only registers a Darwin notification observer and does not hook pointer rendering or change the system cursor. Its injection filter is limited to SpringBoard. iPadOS 27.0.1 injection compatibility has not been established.

**Do not treat this package as a functional iCursor release or install it expecting global cursor customization.** It is published only to preserve the locally verified build artifact for development.

SHA-256: `4688342e19867bbb29d68f05529da82fd96910d820fe67773bd4ad049bad9db9`
