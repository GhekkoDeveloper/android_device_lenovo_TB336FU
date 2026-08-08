#!/usr/bin/env bash
set -euo pipefail

if [[ $# -ne 1 ]]; then
  echo "usage: $0 OUTPUT_DIRECTORY" >&2
  exit 2
fi

TREE="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
OUT="$1"
source "$TREE/tools/reference_artifacts.sh"
REF="$(tb336fu_reference_dir "$TREE")"
tb336fu_require_reference_file "$REF" "recovery_ramdisk_twrp_v1.0.cpio"
tb336fu_require_reference_file "$REF" "images/vendor_boot_stock_271.img"
SOURCE="$REF/recovery_ramdisk_twrp_v1.0.cpio"
BASELINE="$OUT/recovery_ramdisk_BinDroid_a1-persist-clean.cpio"
ADB_CPIO="$OUT/recovery_ramdisk_BinDroid_a1-adb-reference.cpio"
IMAGE="$OUT/vendor_boot_BinDroid_a1-adb-reference.img"

mkdir -p "$OUT"
python3 -c 'import importlib.metadata, lz4.block; assert importlib.metadata.version("lz4") == "4.4.5"' 2>/dev/null || {
  echo "Required Python dependency missing. Run:" >&2
  echo "  python3 -m pip install -r $TREE/tools/requirements-reference.txt" >&2
  exit 1
}

python3 "$TREE/tools/rebuild_a1_baseline.py" \
  "$SOURCE" "$BASELINE" --report "$OUT/a1-baseline-report.txt"
python3 "$TREE/tools/patch_a1_adb_hybrid.py" \
  "$BASELINE" "$ADB_CPIO" --report "$OUT/a1-adb-report.txt"
python3 "$TREE/tools/normalize_vendor_boot.py" reference \
  "$REF/images/vendor_boot_stock_271.img" \
  "$ADB_CPIO" "$IMAGE"

python3 - "$BASELINE" "$ADB_CPIO" "$IMAGE" "$OUT/SHA256SUMS.txt" <<'PY'
import hashlib
import sys
from pathlib import Path

expected = {
    "recovery_ramdisk_BinDroid_a1-persist-clean.cpio":
        "6fd2dd7a26438baf1d557a0de41a9855e4f5f0d17ea2cdff14dd589ce2977d2d",
    "recovery_ramdisk_BinDroid_a1-adb-reference.cpio":
        "9f7e614e1af4e08f52f8bbe79e16e7a1dc910a5cbe669bdf21e99e2693788b04",
    "vendor_boot_BinDroid_a1-adb-reference.img":
        "bfbcc046cf6edfb0d2eef4f0e722715d178c74df2e9bb2ab2717b9ee2689d929",
}
lines = []
for value in sys.argv[1:4]:
    path = Path(value)
    digest = hashlib.sha256(path.read_bytes()).hexdigest()
    if digest != expected[path.name]:
        raise SystemExit(f"{path.name}: expected {expected[path.name]}, got {digest}")
    lines.append(f"{digest}  {path.name}")
Path(sys.argv[4]).write_text("\n".join(lines) + "\n", encoding="utf-8")
print("\n".join(lines))
print("reproducible_a1_validation_passed=true")
PY
