#import <Foundation/Foundation.h>
#import <CoreFoundation/CoreFoundation.h>
#import "Shared/ICursorIPC.h"

static void ICursorConfigurationChanged(CFNotificationCenterRef center,
                                        void *observer,
                                        CFStringRef name,
                                        const void *object,
                                        CFDictionaryRef userInfo) {
    @autoreleasepool {
        NSLog(@"[iCursorTweak] Configuration change notification received.");
        // TODO: Read validated configuration from a supported shared store.
        // No private pointer APIs or process hooks are activated in this scaffold.
    }
}

%ctor {
    @autoreleasepool {
        CFNotificationCenterAddObserver(
            CFNotificationCenterGetDarwinNotifyCenter(),
            NULL,
            ICursorConfigurationChanged,
            ICursorConfigDidChangeNotification,
            NULL,
            CFNotificationSuspensionBehaviorCoalesce
        );
        NSLog(@"[iCursorTweak] Loaded in SpringBoard; pointer hook is not enabled yet.");
    }
}

% dtor {
    CFNotificationCenterRemoveObserver(
        CFNotificationCenterGetDarwinNotifyCenter(),
        NULL,
        ICursorConfigDidChangeNotification,
        NULL
    );
}
