#
# TWRP product for onn11TabletPro
#

$(call inherit-product, $(SRC_TARGET_DIR)/product/core_64_bit_only.mk)
$(call inherit-product, $(SRC_TARGET_DIR)/product/base.mk)
$(call inherit-product, device/boe/onn11TabletPro/device.mk)
$(call inherit-product, vendor/twrp/config/common.mk)

PRODUCT_DEVICE       := onn11TabletPro
PRODUCT_NAME         := twrp_onn11TabletPro
PRODUCT_BRAND        := onn
PRODUCT_MODEL        := 100146660
PRODUCT_MANUFACTURER := BOE
