#!/system/bin/sh

OUTPUT="${1:-/tmp/tb336fu-usb-snapshot.txt}"
ADBD_PID="$(pidof adbd 2>/dev/null | cut -d' ' -f1)"

umask 077

{
    echo "TB336FU passive recovery USB snapshot"
    echo "output=$OUTPUT"
    echo

    echo "== time and uptime =="
    date
    uptime
    cat /proc/uptime
    echo

    echo "== identity =="
    id
    cat /proc/cmdline
    echo

    echo "== selected properties =="
    getprop ro.bootmode
    getprop ro.hardware
    getprop ro.recovery.usb.vid
    getprop ro.recovery.usb.adb.pid
    getprop ro.recovery.usb.fastboot.pid
    getprop persist.sys.usb.config
    getprop sys.usb.config
    getprop sys.usb.configfs
    getprop sys.usb.ffs.ready
    getprop sys.usb.state
    getprop sys.usb.controller
    getprop vendor.usb.ffs.ready
    getprop vendor.usb.controller
    getprop init.svc.adbd
    getprop service.adb.root
    echo

    echo "== all USB properties =="
    getprop | grep -i usb
    echo

    echo "== mounts =="
    mount
    echo
    cat /proc/mounts
    echo

    echo "== available UDCs =="
    ls -la /sys/class/udc
    readlink -f /sys/class/udc/*
    echo

    echo "== gadget top level =="
    ls -la /config /config/usb_gadget /config/usb_gadget/g1
    echo "idVendor:"
    cat /config/usb_gadget/g1/idVendor
    echo "idProduct:"
    cat /config/usb_gadget/g1/idProduct
    echo "bcdUSB:"
    cat /config/usb_gadget/g1/bcdUSB
    echo "bcdDevice:"
    cat /config/usb_gadget/g1/bcdDevice
    echo "UDC:"
    cat /config/usb_gadget/g1/UDC
    echo

    echo "== gadget tree and links =="
    find /config/usb_gadget/g1 -maxdepth 5 -print
    find /config/usb_gadget/g1 -maxdepth 5 -type l -ls
    ls -la /config/usb_gadget/g1/functions
    ls -la /config/usb_gadget/g1/functions/ffs.adb
    ls -la /config/usb_gadget/g1/configs/b.1
    readlink -f /config/usb_gadget/g1/configs/b.1/f1
    echo

    echo "== FunctionFS =="
    ls -la /dev/usb-ffs /dev/usb-ffs/adb
    echo

    echo "== adbd process =="
    echo "adbd_pid=$ADBD_PID"
    ps -A
    ps -AZ
    cat "/proc/$ADBD_PID/status"
    tr '\000' ' ' < "/proc/$ADBD_PID/cmdline"
    echo
    ls -la "/proc/$ADBD_PID/fd"
    readlink -f "/proc/$ADBD_PID/fd/0"
    readlink -f "/proc/$ADBD_PID/fd/1"
    readlink -f "/proc/$ADBD_PID/fd/2"
    readlink -f "/proc/$ADBD_PID/fd/3"
    readlink -f "/proc/$ADBD_PID/fd/4"
    readlink -f "/proc/$ADBD_PID/fd/5"
    readlink -f "/proc/$ADBD_PID/fd/6"
    readlink -f "/proc/$ADBD_PID/fd/7"
    readlink -f "/proc/$ADBD_PID/fd/8"
    cat "/proc/$ADBD_PID/fdinfo/0"
    cat "/proc/$ADBD_PID/fdinfo/1"
    cat "/proc/$ADBD_PID/fdinfo/2"
    cat "/proc/$ADBD_PID/fdinfo/3"
    cat "/proc/$ADBD_PID/fdinfo/4"
    cat "/proc/$ADBD_PID/fdinfo/5"
    cat "/proc/$ADBD_PID/fdinfo/6"
    cat "/proc/$ADBD_PID/fdinfo/7"
    cat "/proc/$ADBD_PID/fdinfo/8"
    echo

    echo "== USB role, Type-C, and debug state =="
    ls -la /sys/class/usb_role
    find /sys/class/usb_role -maxdepth 3 -print
    cat /sys/class/usb_role/*/role
    ls -la /sys/class/typec
    find /sys/class/typec -maxdepth 3 -print
    ls -la /sys/kernel/debug/usb
    find /sys/kernel/debug/usb -maxdepth 4 -print
    echo

    echo "== existing recovery logs =="
    ls -la /tmp /cache/recovery /metadata /sys/fs/pstore
    cat /tmp/recovery.log
    cat /cache/recovery/last_log
    cat /cache/recovery/log
    cat /sys/fs/pstore/*
    echo

    echo "== complete dmesg =="
    dmesg
} > "$OUTPUT" 2>&1

chmod 0600 "$OUTPUT" 2>/dev/null
sync "$OUTPUT" 2>/dev/null
echo "Snapshot complete: $OUTPUT"
