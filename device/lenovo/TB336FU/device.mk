LOCAL_PATH := device/lenovo/TB336FU

PRODUCT_COPY_FILES += \
    $(LOCAL_PATH)/recovery/root/fstab.mt6835:$(TARGET_COPY_OUT_RECOVERY)/root/fstab.mt6835 \
    $(LOCAL_PATH)/recovery/root/fstab.mt8755:$(TARGET_COPY_OUT_RECOVERY)/root/fstab.mt8755 \
    $(LOCAL_PATH)/recovery/root/init.recovery.mt6835.rc:$(TARGET_COPY_OUT_RECOVERY)/root/init.recovery.mt6835.rc \
    $(LOCAL_PATH)/recovery/root/init.recovery.mt8755.rc:$(TARGET_COPY_OUT_RECOVERY)/root/init.recovery.mt8755.rc \
    $(LOCAL_PATH)/recovery/root/init.recovery.service.rc:$(TARGET_COPY_OUT_RECOVERY)/root/init.recovery.service.rc \
    $(LOCAL_PATH)/recovery/root/init.recovery.usb.rc:$(TARGET_COPY_OUT_RECOVERY)/root/init.recovery.usb.rc \
    $(LOCAL_PATH)/recovery/root/init.recovery.ldconfig.rc:$(TARGET_COPY_OUT_RECOVERY)/root/init.recovery.ldconfig.rc \
    $(LOCAL_PATH)/recovery/root/init.recovery.logd.rc:$(TARGET_COPY_OUT_RECOVERY)/root/init.recovery.logd.rc \
    $(LOCAL_PATH)/recovery/root/init.recovery.hlthchrg.rc:$(TARGET_COPY_OUT_RECOVERY)/root/init.recovery.hlthchrg.rc \
    $(LOCAL_PATH)/recovery/root/system/etc/recovery.fstab:$(TARGET_COPY_OUT_RECOVERY)/root/system/etc/recovery.fstab \
    $(LOCAL_PATH)/recovery/root/lib/modules/modules.alias:$(TARGET_COPY_OUT_RECOVERY)/root/lib/modules/modules.alias \
    $(LOCAL_PATH)/recovery/root/lib/modules/modules.dep:$(TARGET_COPY_OUT_RECOVERY)/root/lib/modules/modules.dep \
    $(LOCAL_PATH)/recovery/root/lib/modules/modules.load:$(TARGET_COPY_OUT_RECOVERY)/root/lib/modules/modules.load \
    $(LOCAL_PATH)/recovery/root/lib/modules/modules.load.recovery:$(TARGET_COPY_OUT_RECOVERY)/root/lib/modules/modules.load.recovery \
    $(LOCAL_PATH)/recovery/root/lib/modules/modules.softdep:$(TARGET_COPY_OUT_RECOVERY)/root/lib/modules/modules.softdep

# Project-specific crypto service trigger, when present.
ifneq ($(wildcard $(LOCAL_PATH)/recovery/root/init.recovery.project.rc),)
PRODUCT_COPY_FILES += \
    $(LOCAL_PATH)/recovery/root/init.recovery.project.rc:$(TARGET_COPY_OUT_RECOVERY)/root/init.recovery.project.rc
endif

PRODUCT_PACKAGES += \
    fastbootd \
    init.recovery.service \
    resetprop

PRODUCT_PROPERTY_OVERRIDES += \
    ro.hardware=mt8755 \
    ro.sf.lcd_density=320 \
    ro.adb.secure=0 \
    ro.debuggable=1 \
    ro.secure=0

PRODUCT_USE_DYNAMIC_PARTITIONS := true
PRODUCT_RETROFIT_DYNAMIC_PARTITIONS := false
