#
# TWRP for the onn. 11 Tablet Pro (BOE 100146660, SM6225 khaje / bengal)
#
# Values come from the device's stock 049 recovery_b / vendor_boot_b / dtbo dumps, lpdump and
# live properties, and from on-device tests. See README.md.
#

DEVICE_PATH := device/boe/onn11TabletPro

# Architecture (64-bit only, like the rest of the port)
TARGET_ARCH                := arm64
TARGET_ARCH_VARIANT        := armv8-a
TARGET_CPU_ABI             := arm64-v8a
TARGET_CPU_ABI2            :=
TARGET_CPU_VARIANT         := generic
TARGET_CPU_VARIANT_RUNTIME := cortex-a73

# Platform (ro.board.platform=bengal on the device)
TARGET_BOARD_PLATFORM     := bengal
TARGET_BOOTLOADER_BOARD_NAME := bengal
TARGET_NO_BOOTLOADER      := true
TARGET_USES_UEFI          := true
BOARD_USES_QCOM_HARDWARE  := true

# Kernel: none in the recovery image.
# Stock recovery_a/b are boot header v4 with kernel_size 0. ABL takes the kernel from
# boot_<slot> and the first-stage ramdisk + modules from vendor_boot_<slot>, which already
# loads touch (focaltech_fts), display (msm_drm, boe_*) and UFS via modules.load.recovery.
TARGET_KERNEL_ARCH        := arm64
TARGET_KERNEL_HEADER_ARCH := arm64
TARGET_PREBUILT_KERNEL    := /dev/null
BOARD_KERNEL_IMAGE_NAME   := Image
BOARD_KERNEL_PAGESIZE     := 4096
BOARD_BOOT_HEADER_VERSION := 4
BOARD_MKBOOTIMG_ARGS      += --header_version $(BOARD_BOOT_HEADER_VERSION)
BOARD_MKBOOTIMG_ARGS      += --pagesize $(BOARD_KERNEL_PAGESIZE)
BOARD_USES_GENERIC_KERNEL_IMAGE          := true
BOARD_EXCLUDE_KERNEL_FROM_RECOVERY_IMAGE := true
BOARD_MOVE_GSI_AVB_KEYS_TO_VENDOR_BOOT   := true

# Dedicated recovery partition (Virtual A/B, but not recovery-as-boot)
BOARD_USES_RECOVERY_AS_BOOT :=
BOARD_MOVE_RECOVERY_RESOURCES_TO_VENDOR_BOOT :=
# stock recovery ramdisk is legacy LZ4
BOARD_RAMDISK_USE_LZ4 := true

# Partitions (sizes from the device / V2 BoardConfig)
BOARD_FLASH_BLOCK_SIZE                := 262144
BOARD_RECOVERYIMAGE_PARTITION_SIZE    := 104857600
BOARD_BOOTIMAGE_PARTITION_SIZE        := 100663296
BOARD_VENDOR_BOOTIMAGE_PARTITION_SIZE := 100663296
BOARD_USES_METADATA_PARTITION := true
BOARD_USES_VENDOR_DLKMIMAGE   := true
BOARD_USES_SYSTEM_DLKMIMAGE   := true
BOARD_USES_SYSTEM_EXTIMAGE    := true

# Dynamic partitions: super 6442450944, group qti_dynamic_partitions max 6438256640 (lpdump)
BOARD_SUPER_PARTITION_SIZE        := 6442450944
BOARD_SUPER_PARTITION_GROUPS      := qti_dynamic_partitions
BOARD_QTI_DYNAMIC_PARTITIONS_SIZE := 6438256640
BOARD_QTI_DYNAMIC_PARTITIONS_PARTITION_LIST := system system_ext product vendor vendor_dlkm system_dlkm odm

# Build-system only: TWRP builds no partition images, but board_config.mk needs a type
# for each copy-out partition. The real filesystems are read from recovery.fstab.
BOARD_PARTITION_LIST := SYSTEM_EXT PRODUCT VENDOR VENDOR_DLKM SYSTEM_DLKM ODM
$(foreach p, $(BOARD_PARTITION_LIST), $(eval BOARD_$(p)IMAGE_FILE_SYSTEM_TYPE := ext4))
$(foreach p, $(BOARD_PARTITION_LIST), $(eval TARGET_COPY_OUT_$(p) := $(call to-lower, $(p))))

# Filesystems
TARGET_USERIMAGES_USE_EXT4 := true
TARGET_USERIMAGES_USE_F2FS := true
TARGET_USES_MKE2FS         := true

# AVB: the recovery image is left unsigned, like stock recovery_b (no AVB footer).
BOARD_AVB_ENABLE := false

# SELinux: recovery-only policy, see sepolicy/recovery.te
BOARD_VENDOR_SEPOLICY_DIRS += $(DEVICE_PATH)/sepolicy

# Minimal-manifest build
ALLOW_MISSING_DEPENDENCIES := true
BUILD_BROKEN_DUP_RULES := true
BUILD_BROKEN_ELF_PREBUILT_PRODUCT_COPY_FILES := true
BUILD_BROKEN_MISSING_REQUIRED_MODULES := true

# Recovery
TARGET_RECOVERY_FSTAB        := $(DEVICE_PATH)/recovery/root/system/etc/recovery.fstab
TARGET_SYSTEM_PROP           := $(DEVICE_PATH)/system.prop
TARGET_RECOVERY_PIXEL_FORMAT := RGBX_8888
TARGET_RECOVERY_QCOM_RTC_FIX := true

# Security patch: keep in step with boot_b (2026-09-05, KeyMint-bound). Never a
# far-future value. The image header itself carries no os_version / os_patch_level,
# like stock: scripts/build.sh repacks the ramdisk without them.
PLATFORM_SECURITY_PATCH := 2026-09-05
VENDOR_SECURITY_PATCH   := 2025-05-05
BOOT_SECURITY_PATCH     := 2026-09-05

# ---------------- TWRP ----------------
TW_THEME              := portrait_hdpi
# Display: the ft8206 panel is mounted 180 degrees (DTBO: qcom,mdss-dsi-panel-orientation = "180";
# Android's composer compensates, TWRP's DRM backend does not). TW_ROTATION rotates only the
# picture, not touch, and focaltech fts_ts already reports upright coordinates, so: rotate 180,
# no touch flip. Owner tests 2026-12-08: rotation 0 = upside-down picture with upright taps;
# rotation 180 + flip X/Y = upright picture with mirrored taps.
TW_ROTATION := 180
TW_DEFAULT_LANGUAGE   := en
TW_EXTRA_LANGUAGES    := false
TW_FRAMERATE          := 60
# TW_NO_SCREEN_BLANK would require a hard-coded TW_MAX_BRIGHTNESS (minuitwrp/graphics_fbdev.cpp).
TW_SCREEN_BLANK_ON_BOOT := false
# In recovery the backlight registers as mp3314 (boe_backlight.ic_name=mp3314), not
# panel0-backlight. Its max_brightness (4095) is read at runtime (data.cpp).
TW_BRIGHTNESS_PATH    := "/sys/class/backlight/mp3314/brightness"

# Debug and logs: the reason this recovery exists
TWRP_INCLUDE_LOGCAT     := true
TARGET_USES_LOGD        := true
TW_INCLUDE_RESETPROP    := true
TW_INCLUDE_LIBRESETPROP := true
TW_INCLUDE_REPACKTOOLS  := true
TW_INCLUDE_LPTOOLS      := true
TW_USE_TOOLBOX          := true

# Not in v1:
# - decryption: userdata is FBE + metadata encryption with wrappedkey_v0 (QTI KeyMint /
#   qseecomd). Needs vendor blobs in the recovery ramdisk; planned as phase 2.
# - fastbootd / slot switching: needs a QTI boot-control HAL in recovery.
TW_EXCLUDE_APEX        := true
# USB: adb only, on recovery init.rc's configfs gadget (GKI has no android_usb).
# With MTP, TWRP switches sys.usb.config to "mtp,adb", for which init.rc has no configfs
# rule: the gadget went to "none" and adb dropped off the host (test 1, 2026-12-08).
# The default init.recovery.usb.rc only drives the legacy android_usb interface.
TW_EXCLUDE_MTP              := true
TW_EXCLUDE_DEFAULT_USB_INIT := true
TW_USE_SERIALNO_PROPERTY_FOR_DEVICE_ID := true

# fastbootd (adb reboot fastboot lands in TWRP, which hands over to fastbootd)
TW_INCLUDE_FASTBOOTD := true

# Keep recovery.fstab authoritative: otherwise TWRP re-reads /data and /metadata
# from the vendor fstab into /etc/additional.fstab and /metadata loses "ro".
TW_SKIP_ADDITIONAL_FSTAB := true

# A14 installs hwservicemanager in system_ext; TWRP's relink list still looks in
# system/bin, so HIDL (boot HAL) had no hwservicemanager in recovery.
TW_RECOVERY_ADDITIONAL_RELINK_BINARY_FILES += $(TARGET_OUT_SYSTEM_EXT_EXECUTABLES)/hwservicemanager
