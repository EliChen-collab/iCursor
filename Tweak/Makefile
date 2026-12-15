ARCHS = arm64 arm64e
TARGET = iphone:clang:latest:15.0
THEOS_PACKAGE_SCHEME = rootless

include $(THEOS)/makefiles/common.mk

TWEAK_NAME = iCursorTweak
iCursorTweak_FILES = Tweak.xm
iCursorTweak_FRAMEWORKS = Foundation CoreFoundation
iCursorTweak_CFLAGS = -fobjc-arc

include $(THEOS_MAKE_PATH)/tweak.mk
