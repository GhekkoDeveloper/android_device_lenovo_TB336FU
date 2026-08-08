#!/usr/bin/env bash
set -euo pipefail
ROOT="${ANDROID_BUILD_TOP:-$HOME/android}"
TREE="$ROOT/device/lenovo/TB336FU"
required=(
  BoardConfig.mk device.mk AndroidProducts.mk twrp_TB336FU.mk recovery.fstab
  prebuilt/kernel prebuilt/dtb prebuilt/dtbo.img prebuilt/vendor_ramdisk_stock_271.lz4
  recovery/root/fstab.mt6835 recovery/root/init.recovery.mt6835.rc
  tools/normalize_vendor_boot.py tools/patch_a1_adb_hybrid.py
  tools/build_a1_adb_hybrid.sh tools/rebuild_a1_baseline.py
  tools/build_reproducible_a1.sh tools/requirements-reference.txt
)
for f in "${required[@]}"; do [[ -f "$TREE/$f" ]] || { echo "MISSING: $f"; exit 1; }; done
[[ $(stat -c%s "$TREE/prebuilt/dtb") -eq 192119 ]]
[[ $(stat -c%s "$TREE/prebuilt/dtbo.img") -eq 8388608 ]]
[[ $(stat -c%s "$TREE/prebuilt/vendor_ramdisk_stock_271.lz4") -eq 27426562 ]]
python3 "$TREE/tools/normalize_vendor_boot.py" info "$TREE/stock_reference/images/vendor_boot_stock_271.img" >/dev/null
python3 "$TREE/tools/normalize_vendor_boot.py" info "$TREE/stock_reference/images/vendor_boot_twrp_v1.0.img" >/dev/null
echo "TB336FU tree and reference artifacts: OK"
