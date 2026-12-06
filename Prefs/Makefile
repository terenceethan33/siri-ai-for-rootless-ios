export THEOS_PACKAGE_SCHEME = rootless
TARGET := iphone:clang:latest:15.0
ARCHS = arm64

include $(THEOS)/makefiles/common.mk

BUNDLE_NAME = SiriAIPrefs

SiriAIPrefs_FILES = SiriAIRootListController.m
SiriAIPrefs_FRAMEWORKS = UIKit
SiriAIPrefs_PRIVATE_FRAMEWORKS = Preferences
SiriAIPrefs_INSTALL_PATH = /Library/PreferenceBundles

include $(THEOS_MAKE_PATH)/bundle.mk
