LOCAL_PATH := $(call my-dir)

ifeq ($(TARGET_DEVICE),onn11TabletPro)
include $(call all-subdir-makefiles,$(LOCAL_PATH))
endif
