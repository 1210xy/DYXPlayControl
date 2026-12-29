ARCHS = arm64 arm64e
TARGET = iphone:clang:latest:15.0
INSTALL_TARGET_PROCESSES = Aweme

include $(THEOS)/makefiles/common.mk

TWEAK_NAME = DYXPlayControl
DYXPlayControl_FILES = Tweak.xm
DYXPlayControl_CFLAGS = -fobjc-arc
DYXPlayControl_FRAMEWORKS = UIKit Foundation

include $(THEOS_MAKE_PATH)/tweak.mk
