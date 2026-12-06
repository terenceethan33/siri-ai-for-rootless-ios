export THEOS_PACKAGE_SCHEME = rootless
TARGET := iphone:clang:latest:15.0
ARCHS = arm64

include $(THEOS)/makefiles/common.mk

TWEAK_NAME = SiriAI

SiriAI_FILES = Tweak.x
SiriAI_CFLAGS = -fobjc-arc
SiriAI_FRAMEWORKS = Foundation UIKit AVFoundation
SiriAI_PRIVATE_FRAMEWORKS = AssistantServices SiriUI

include $(THEOS_MAKE_PATH)/tweak.mk

SUBPROJECTS += Prefs
include $(THEOS_MAKE_PATH)/aggregate.mk
