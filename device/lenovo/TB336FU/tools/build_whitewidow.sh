#!/usr/bin/env bash
set -euo pipefail
ROOT="${ANDROID_BUILD_TOP:-$HOME/android}"
TREE="$ROOT/device/lenovo/TB336FU"
OUT="$ROOT/out/target/product/TB336FU"
INPUT="$OUT/vendor_boot.img"
OUTPUT="$OUT/vendor_boot_WhiteWidow.img"

[[ -f "$INPUT" ]] || { echo "Missing $INPUT. Run mka vendorbootimage first." >&2; exit 1; }
python3 -c 'import lz4.block' 2>/dev/null || {
  echo "Python lz4 module missing. Install with: python3 -m pip install lz4" >&2; exit 1;
}
python3 "$TREE/tools/normalize_vendor_boot.py" normalize "$INPUT" "$OUTPUT"
echo
echo "Ready: $OUTPUT"
sha256sum "$OUTPUT"
