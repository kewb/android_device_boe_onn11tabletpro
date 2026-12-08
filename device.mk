#
# TWRP device config for onn11TabletPro
#

LOCAL_PATH := device/boe/onn11TabletPro

# Virtual A/B with a vendor ramdisk (lpdump: metadata 10.2, VAB)
$(call inherit-product, $(SRC_TARGET_DIR)/product/virtual_ab_ota/launch_with_vendor_ramdisk.mk)
$(call inherit-product, $(SRC_TARGET_DIR)/product/emulated_storage.mk)

PRODUCT_USE_DYNAMIC_PARTITIONS := true
PRODUCT_BUILD_SUPER_PARTITION  := false

AB_OTA_UPDATER := true
AB_OTA_PARTITIONS += boot dtbo init_boot odm product recovery system system_dlkm \
    system_ext vbmeta vbmeta_system vendor vendor_boot vendor_dlkm

# Vendor API 33 (ro.board.api_level), first API 34
PRODUCT_SHIPPING_API_LEVEL  := 34
BOARD_SHIPPING_API_LEVEL    := 33
PRODUCT_TARGET_VNDK_VERSION := 33

# Display 1280x1840, 280 dpi
TARGET_SCREEN_WIDTH   := 1280
TARGET_SCREEN_HEIGHT  := 1840
TARGET_SCREEN_DENSITY := 280

PRODUCT_SOONG_NAMESPACES += $(LOCAL_PATH)

# No kernel in this image (taken from boot_<slot>), so there is no config to check.
PRODUCT_OTA_ENFORCE_VINTF_KERNEL_REQUIREMENTS := false

# Slot info and switching: QTI boot control HAL (source in Android.bp)
PRODUCT_PACKAGES += \
    android.hardware.boot@1.2-impl-qti.recovery

# fastbootd in recovery (adb reboot fastboot)
PRODUCT_PACKAGES += \
    android.hardware.fastboot@1.1-impl-mock \
    fastbootd

# hwservicemanager only registers HALs declared in VINTF; the real vendor
# manifest is not mounted when TWRP starts.
PRODUCT_COPY_FILES += \
    $(LOCAL_PATH)/vintf/manifest.xml:$(TARGET_COPY_OUT_RECOVERY)/root/vendor/etc/vintf/manifest.xml

# logd aborts without task profiles; TWRP ships them only with TW_INCLUDE_CRYPTO.
PRODUCT_COPY_FILES += \
    system/core/libprocessgroup/profiles/task_profiles.json:$(TARGET_COPY_OUT_RECOVERY)/root/system/etc/task_profiles.json
