#!/usr/bin/env bash
set -euo pipefail
ROOT="${ANDROID_BUILD_TOP:-$HOME/android}"
TREE="$ROOT/device/lenovo/TB336FU"
source "$TREE/tools/reference_artifacts.sh"
stat_size() {
  if stat -c%s "$1" >/dev/null 2>&1; then
    stat -c%s "$1"
  else
    stat -f%z "$1"
  fi
}
required=(
  BoardConfig.mk device.mk AndroidProducts.mk twrp_TB336FU.mk recovery.fstab
  prebuilt/kernel prebuilt/dtb prebuilt/dtbo.img prebuilt/vendor_ramdisk_stock_271.lz4
  recovery/root/fstab.mt6835 recovery/root/init.recovery.mt6835.rc
  tools/normalize_vendor_boot.py tools/patch_a1_adb_hybrid.py
  tools/build_a1_adb_hybrid.sh tools/rebuild_a1_baseline.py
  tools/build_reproducible_a1.sh tools/requirements-reference.txt
  tools/reference_artifacts.sh
)
for f in "${required[@]}"; do [[ -f "$TREE/$f" ]] || { echo "MISSING: $f"; exit 1; }; done
[[ $(stat_size "$TREE/prebuilt/dtb") -eq 192119 ]]
[[ $(stat_size "$TREE/prebuilt/dtbo.img") -eq 8388608 ]]
[[ $(stat_size "$TREE/prebuilt/vendor_ramdisk_stock_271.lz4") -eq 27426562 ]]
if [[ -n "${TB336FU_REFERENCE_DIR:-}" || -f "$TREE/stock_reference/images/vendor_boot_stock_271.img" ]]; then
  REF="$(tb336fu_reference_dir "$TREE")"
  tb336fu_require_reference_file "$REF" "images/vendor_boot_stock_271.img"
  tb336fu_require_reference_file "$REF" "images/vendor_boot_twrp_v1.0.img"
  python3 "$TREE/tools/normalize_vendor_boot.py" info "$REF/images/vendor_boot_stock_271.img" >/dev/null
  python3 "$TREE/tools/normalize_vendor_boot.py" info "$REF/images/vendor_boot_twrp_v1.0.img" >/dev/null
  echo "TB336FU tree and reference artifacts: OK"
else
  echo "TB336FU tree: OK"
  echo "Reference artifact checks skipped; set TB336FU_REFERENCE_DIR to verify them."
fi
