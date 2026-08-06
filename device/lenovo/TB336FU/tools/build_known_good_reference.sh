#!/usr/bin/env bash
set -euo pipefail
ROOT="${ANDROID_BUILD_TOP:-$HOME/android}"
TREE="$ROOT/device/lenovo/TB336FU"
OUT="$ROOT/out/target/product/TB336FU"
mkdir -p "$OUT"
python3 -c 'import lz4.block' 2>/dev/null || {
  echo "Python lz4 module missing. Install with: python3 -m pip install lz4" >&2; exit 1;
}
python3 "$TREE/tools/normalize_vendor_boot.py" reference \
  "$TREE/stock_reference/images/vendor_boot_stock_271.img" \
  "$TREE/stock_reference/recovery_ramdisk_twrp_v1.0.cpio" \
  "$OUT/vendor_boot_WhiteWidow_reference.img"
echo "Reference image created: $OUT/vendor_boot_WhiteWidow_reference.img"
