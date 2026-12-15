#import <Foundation/Foundation.h>
#import <CoreFoundation/CoreFoundation.h>

/// Shared protocol identifiers. The controller-side writer is not enabled yet:
/// a cross-process storage mechanism must be validated for the target iPadOS.
static NSString * const ICursorConfigDomain = @"com.icursor.shared";
static CFStringRef const ICursorConfigDidChangeNotification =
    CFSTR("com.icursor.shared.config-changed");

static NSString * const ICursorKeyEnabled = @"enabled";
static NSString * const ICursorKeySize = @"size";
static NSString * const ICursorKeyColorHex = @"colorHex";
static NSString * const ICursorKeyShadowEnabled = @"shadowEnabled";
static NSString * const ICursorKeyClickAnimationEnabled = @"clickAnimationEnabled";
