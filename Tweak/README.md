# iCursor Tweak

The Theos target builds an app-loadable iCursorTweak.dylib. The primary app-injection route is **LCSign + LoadControl**. The rootless Debian package remains a separate optional jailbreak packaging route.

## LoadControl plugin

Build the standalone plugin from the repository root on macOS with Theos and an iOS SDK installed:

    ./Scripts/build-loadcontrol-plugin.sh

Outputs:

- Build/iCursorTweak-LoadControl.dylib — direct dylib import.
- Build/iCursorTweak-LoadControl.zip — ZIP containing the dylib and these instructions.

In LCSign, open a target app project, add the dylib/ZIP as a plugin, choose **LoadControl** (not the main-executable injection path), then sign and install the modified app. Enable the plugin for that app and relaunch it. Test one app you own at a time and keep a clean IPA backup.

## Injected-app features

- Adds an app-local floating iCursor button directly inside the injected app's window. The button can be dragged and tapped to open or close its control panel.
- The panel changes the cursor style (macOS, Windows, Classic), size, color, and drop shadow.
- Settings are saved in that target app's own preferences, so each injected app can have independent cursor settings.
- Uses public UIKit UIPointerInteraction callbacks to hide the native pointer in the covered window and draw a colored cursor layer at the pointer's reported location.
- The SpringBoard-only iCursorTweak.plist filter is for the separate jailbreak/Substrate route; LoadControl chooses the target app.

## Important compatibility limits

This is an app-scoped pointer overlay, not a system-wide pointer replacement. Apps that create additional windows, install their own pointer interactions, use custom rendering surfaces, or otherwise manage pointer behavior may partially override or conflict with the overlay. The current injected panel supports built-in vector styles; importing a PNG/GIF into the controller app does not automatically transfer that image into another app. The cursor gently scales down while the pointer button is held and returns to its original size on release. Controller-to-target settings synchronization is not implemented yet.

A successful build or successful dylib load does not prove runtime compatibility with every app or with iPadOS 27.0.1. Test in one recoverable app first. If the app crashes, remove/disable the plugin for that app in LoadControl and restore the original IPA.

## Separate rootless package

For a compatible jailbreak environment only:

    make package

Do not import the rootless Debian package as the LoadControl plugin when the standalone dylib or ZIP is available.
