#!/usr/bin/env bash
set -euo pipefail

if [[ $# -ne 2 ]]; then
  echo "usage: $0 A1_RECOVERY_CPIO OUTPUT_VENDOR_BOOT" >&2
  exit 2
fi

TREE="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
source "$TREE/tools/reference_artifacts.sh"
REF="$(tb336fu_reference_dir "$TREE")"
tb336fu_require_reference_file "$REF" "images/vendor_boot_stock_271.img"
BASELINE_CPIO="$1"
OUTPUT_IMAGE="$2"
OUTPUT_DIR="$(dirname "$OUTPUT_IMAGE")"
OUTPUT_NAME="$(basename "$OUTPUT_IMAGE" .img)"
PATCHED_CPIO="$OUTPUT_DIR/${OUTPUT_NAME}.recovery.cpio"
REPORT="$OUTPUT_DIR/${OUTPUT_NAME}.patch-report.txt"

mkdir -p "$OUTPUT_DIR"
python3 -c 'import lz4.block' 2>/dev/null || {
  echo "Python lz4 module missing. Install it with: python3 -m pip install lz4" >&2
  exit 1
}

python3 "$TREE/tools/patch_a1_adb_hybrid.py" \
  "$BASELINE_CPIO" "$PATCHED_CPIO" --report "$REPORT"
python3 "$TREE/tools/normalize_vendor_boot.py" reference \
  "$REF/images/vendor_boot_stock_271.img" \
  "$PATCHED_CPIO" "$OUTPUT_IMAGE"
sha256sum "$OUTPUT_IMAGE" "$PATCHED_CPIO"
