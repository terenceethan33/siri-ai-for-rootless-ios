THEOS_PACKAGE_SCHEME = rootless
include $(THEOS)/makefiles/common.mk
TWEAK_NAME = SiriAI
SiriAI_FILES = Tweak.x
include $(THEOS_MAKE_PATH)/tweak.mk
