export TARGET = iphone:clang:latest:15.0
ARCHS = arm64
THEOS_PACKAGE_SCHEME = rootless

INSTALL_TARGET_PROCESSES = SpringBoard

include $(THEOS)/makefiles/common.mk

TWEAK_NAME = AuroraGlass

AuroraGlass_FILES = Tweak.x
AuroraGlass_CFLAGS = -fobjc-arc -Wall -Wno-unused-function
AuroraGlass_FRAMEWORKS = UIKit QuartzCore CoreGraphics

SUBPROJECTS += auroraglassprefs

include $(THEOS_MAKE_PATH)/tweak.mk
include $(THEOS_MAKE_PATH)/aggregate.mk
