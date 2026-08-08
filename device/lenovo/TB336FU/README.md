# Lenovo TB336FU (sycamore_row_wifi) — TWRP device tree

Maintainer: **White Widow**  
Device: Lenovo TB336FU  
Platform: MediaTek MT6835 / board `mt8755`  
Stock base: Android 16, Lenovo build 271  
Boot architecture: Android boot header v4 / GKI / A/B / recovery in `vendor_boot`

## What is proven from the supplied firmware

- `vendor_boot` partition size: 67,108,864 bytes
- header version: 4
- page size: 4096
- stock command line: `bootopt=64S3,32N2,64N2`
- DTB size: 192,119 bytes
- stock vendor ramdisk: one unnamed `PLATFORM` entry
- known-working TWRP v1.0: one unnamed `PLATFORM` entry
- the known-working TWRP payload decompresses to the exact stock CPIO followed by the TWRP recovery CPIO
- `boot.img`: header v4, kernel only
- `init_boot.img`: header v4, generic ramdisk only
- `dtbo.img`: 8 MiB stock image
- `vendor_dlkm` and `odm_dlkm`: EROFS

## Why a normal build needs post-processing

The Android/TWRP build system can emit separate platform and recovery ramdisk
fragments. The TB336FU known-working image instead uses one unnamed `PLATFORM`
entry containing one LZ4-legacy stream whose uncompressed data is:

```
stock platform CPIO + TWRP recovery CPIO
```

`tools/normalize_vendor_boot.py` performs that exact structural conversion at
the **uncompressed CPIO level**. Merely concatenating compressed LZ4 payloads is
not equivalent and is intentionally not used here.

## Install this tree

Keep your old tree backed up, then place this directory at:

```
~/android/device/lenovo/TB336FU
```

Verify:

```bash
cd ~/android
export ANDROID_BUILD_TOP=$PWD
device/lenovo/TB336FU/tools/verify_tree.sh
```

## Build from source

```bash
cd ~/android
source build/envsetup.sh
lunch twrp_TB336FU-eng
mka vendorbootimage
python3 -m pip install --user lz4   # once, when needed
device/lenovo/TB336FU/tools/build_whitewidow.sh
```

Output:

```
out/target/product/TB336FU/vendor_boot_WhiteWidow.img
```

Inspect before flashing:

```bash
python3 device/lenovo/TB336FU/tools/normalize_vendor_boot.py info \
  out/target/product/TB336FU/vendor_boot_WhiteWidow.img
```

Expected important lines:

```
entries=1
[0] type=PLATFORM name=''
```

## Rebuild a known-good v1.0-layout reference image

This does not compile new TWRP. It combines the supplied stock platform CPIO
with the recovery CPIO extracted from the supplied working TWRP v1.0 image:

```bash
cd ~/android
export ANDROID_BUILD_TOP=$PWD
export TB336FU_REFERENCE_DIR=/path/to/TWRP-reference-binary-bundle/device/lenovo/TB336FU/stock_reference
device/lenovo/TB336FU/tools/build_known_good_reference.sh
```

Output:

```
out/target/product/TB336FU/vendor_boot_WhiteWidow_reference.img
```

This is useful as a packaging/control test. The original supplied working image
is retained in the external reference artifact bundle for binary comparison.

## Flash slot A

```cmd
fastboot flash vendor_boot_a vendor_boot_WhiteWidow.img
fastboot reboot recovery
```

Always retain the stock restore image. Do not flash `vbmeta`, `lk`, `boot`, or
`init_boot` merely to test this recovery tree.

## Runtime validation still required

A device tree can be statically validated, but no one can honestly guarantee
full runtime functionality without testing on the physical tablet. Test in this
order: boot/UI, touch, ADB, MTP, brightness, `/data` decryption, SD/USB storage,
fastbootd, backup/restore, slot switching, and reboot targets. Capture
`/tmp/recovery.log`, `dmesg`, and `logcat` for any failure.
