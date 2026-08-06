$(call inherit-product, $(SRC_TARGET_DIR)/product/core_64_bit.mk)
$(call inherit-product, $(SRC_TARGET_DIR)/product/base.mk)
$(call inherit-product, vendor/twrp/config/common.mk)
$(call inherit-product, device/lenovo/TB336FU/device.mk)

PRODUCT_DEVICE := TB336FU
PRODUCT_NAME := twrp_TB336FU
PRODUCT_BRAND := Lenovo
PRODUCT_MODEL := Lenovo TB336FU
PRODUCT_MANUFACTURER := Lenovo
PRODUCT_RELEASE_NAME := sycamore_row_wifi

PRODUCT_GMS_CLIENTID_BASE := android-lenovo
