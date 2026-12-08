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
