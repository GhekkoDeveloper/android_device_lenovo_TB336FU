# BinDroid TB336FU A1 ADB Reference

This branch preserves the reproducible, hardware-tested recovery baseline for
the Lenovo TB336FU on Lenovo firmware `17.5.10.271`.

## Scope

The reference is a deterministic recovery reconstruction and vendor_boot
repack. It is not represented as a fresh compilation of every TWRP userspace
binary. The original TWRP v1.0 recovery CPIO is the binary provenance anchor;
all BinDroid a1 and ADB changes are applied by reviewed, fail-closed source
tools in this repository.

No private CPIO, local output directory, or generated a1 baseline CPIO is
required. Lightweight checkouts do require the matching public reference
artifact bundle, selected with `TB336FU_REFERENCE_DIR`.

## Reproduce

Requirements:

- Linux with Python 3
- Pinned Python dependency:
  `python3 -m pip install -r device/lenovo/TB336FU/tools/requirements-reference.txt`
- Matching reference artifact bundle containing `stock_reference` files
- Approximately 250 MiB free output space

From the repository root:

```bash
export TB336FU_REFERENCE_DIR=/path/to/TWRP-reference-binary-bundle/device/lenovo/TB336FU/stock_reference
device/lenovo/TB336FU/tools/build_reproducible_a1.sh out/a1-reference
```

The command performs four fail-closed stages:

1. Verifies the original recovery CPIO hash.
2. Reconstructs the exact tested `a1-persist-clean` CPIO using six controlled
   path transformations while preserving entry order and metadata.
3. Applies the seven-byte ADB-only patch to the verified recovery executable.
4. Combines the result with the stock `.271` platform ramdisk and
   normalizes vendor_boot to one unnamed PLATFORM entry.

## Expected Outputs

```text
6fd2dd7a26438baf1d557a0de41a9855e4f5f0d17ea2cdff14dd589ce2977d2d  recovery_ramdisk_BinDroid_a1-persist-clean.cpio
9f7e614e1af4e08f52f8bbe79e16e7a1dc910a5cbe669bdf21e99e2693788b04  recovery_ramdisk_BinDroid_a1-adb-reference.cpio
bfbcc046cf6edfb0d2eef4f0e722715d178c74df2e9bb2ab2717b9ee2689d929  vendor_boot_BinDroid_a1-adb-reference.img
```

The final hash is byte-identical to the recovery already tested on the
physical tablet with responsive TWRP UI, root ADB, successful push/pull,
ConfigFS `f1 -> ffs.adb`, UDC `11201000.usb0`, and a repeat recovery boot.

## Controlled A1 Changes

The exact a1 baseline differs from the tracked original recovery CPIO in six
paths only:

- `fstab.mt6835`
- `fstab.mt8755`
- `system/etc/recovery.fstab`
- `prop.default`
- `system/bin/recovery`
- `system/bin/twrp`

The fstab files move settings storage to `/persist`, the property changes the
build host label to `BinDroid`, and both binaries receive the same fixed-width
version string `3.7.1_16-BinDroid-TB336FU-a1`. The subsequent ADB patch changes
only the single pooled `mtp,adb` literal in `system/bin/recovery` to a
zero-padded `adb` value.

## Safety

The generated image is specific to the audited TB336FU `.271` vendor_boot
layout and tested slot A workflow. Verify product, active slot, bootloader
state, partition size, image hash, battery, and rollback images before
flashing. Do not treat this reference as proof that data decryption, MTP,
backup, restore, or ZIP installation works.
