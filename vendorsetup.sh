#
# OrangeFox build settings for the Amazon Fire HD 8 / HD 8 Plus, 12th Gen (raspite)
#
# build.sh copies this file to:
#   device/amazon/mt8169-common/raspite/vendorsetup.sh
# "source build/envsetup.sh" then picks it up automatically. The tree is shared
# with tungsten, so nothing is set unless FOX_BUILD_DEVICE says raspite.
#

if [ "$FOX_BUILD_DEVICE" = "raspite" ]; then
    export ALLOW_MISSING_DEPENDENCIES=true
    export LC_ALL="C"

    export FOX_TARGET_DEVICES="raspite"
    export FOX_BUILD_TYPE="Unofficial"
    export OF_MAINTAINER="${OF_MAINTAINER:-raspite-port}"

    # raspite is A-only with its own recovery partition: do not set FOX_AB_DEVICE,
    # FOX_VIRTUAL_AB_DEVICE or FOX_VENDOR_BOOT_RECOVERY.

    # Skip OrangeFox's Xiaomi/MIUI features and its automatic patching of the
    # boot image after a ROM flash. Also hides the MIUI OTA menu.
    export FOX_VANILLA_BUILD=1

    # DO NOT set OF_USE_LZMA_COMPRESSION=1. This kernel is built with only
    # CONFIG_RD_GZIP and CONFIG_RD_LZ4, so an LZMA ramdisk will not boot.
    unset OF_USE_LZMA_COMPRESSION

    # Theme canvas is 1080 wide. 1728 is the exact 800x1280 ratio, but the layouts
    # are drawn for at least 1920, so keep 1920 to avoid clipping at the bottom.
    export OF_SCREEN_H=1920
    export OF_STATUS_H=72
    export OF_HIDE_NOTCH=0
    export OF_ALLOW_DISABLE_NAVBAR=1

    # Assumed: no camera flash on this tablet.
    export OF_FLASHLIGHT_ENABLE=0
    export OF_USE_GREEN_LED=0

    # Keep the image inside the 48 MiB recovery partition.
    # FOX_SIZE=lean (default) | drastic
    export FOX_DELETE_AROMAFM=1
    export FOX_EXCLUDE_NANO_EDITOR=1
    export FOX_REMOVE_AAPT=1
    if [ "$FOX_SIZE" = "drastic" ]; then
        export FOX_DRASTIC_SIZE_REDUCTION=1
    fi
fi
