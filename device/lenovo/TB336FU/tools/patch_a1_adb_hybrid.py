#!/usr/bin/env python3
"""Patch the verified BinDroid a1 recovery CPIO to preserve ConfigFS ADB."""

from __future__ import annotations

import argparse
import hashlib
from pathlib import Path


EXPECTED_CPIO_SHA256 = "6fd2dd7a26438baf1d557a0de41a9855e4f5f0d17ea2cdff14dd589ce2977d2d"
EXPECTED_RECOVERY_SHA256 = "ed90173f7cc26453aa132e472dc5f88d9c42b947dbe5bfd22826dee297ac1686"
TARGET = "system/bin/recovery"
OLD_LITERAL = b"mtp,adb"
NEW_LITERAL = b"adb\0\0\0\0"


def sha256(data: bytes) -> str:
    return hashlib.sha256(data).hexdigest()


def align4(value: int) -> int:
    return (value + 3) & ~3


def find_newc_entry(cpio: bytes, target: str) -> tuple[int, int, int]:
    offset = 0
    while offset + 110 <= len(cpio):
        if cpio[offset : offset + 6] not in (b"070701", b"070702"):
            raise ValueError(f"invalid newc header at offset {offset:#x}")
        fields = [int(cpio[offset + 6 + i * 8 : offset + 14 + i * 8], 16) for i in range(13)]
        mode, file_size, name_size = fields[1], fields[6], fields[11]
        name_start = offset + 110
        name_end = name_start + name_size
        if name_end > len(cpio) or cpio[name_end - 1 : name_end] != b"\0":
            raise ValueError(f"invalid newc name at offset {offset:#x}")
        name = cpio[name_start : name_end - 1].decode("utf-8", "strict")
        data_start = align4(name_end)
        data_end = data_start + file_size
        if data_end > len(cpio):
            raise ValueError(f"truncated newc payload for {name}")
        if name == target:
            return data_start, data_end, mode
        if name == "TRAILER!!!":
            break
        offset = align4(data_end)
    raise ValueError(f"{target} not found")


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("baseline_cpio", type=Path)
    parser.add_argument("patched_cpio", type=Path)
    parser.add_argument("--report", type=Path)
    args = parser.parse_args()

    original_cpio = args.baseline_cpio.read_bytes()
    if sha256(original_cpio) != EXPECTED_CPIO_SHA256:
        raise ValueError("input is not the verified BinDroid a1-persist-clean recovery CPIO")

    start, end, mode = find_newc_entry(original_cpio, TARGET)
    original_recovery = original_cpio[start:end]
    if sha256(original_recovery) != EXPECTED_RECOVERY_SHA256:
        raise ValueError("embedded recovery executable does not match the verified a1 binary")
    if original_recovery.count(OLD_LITERAL) != 1:
        raise ValueError("expected exactly one pooled mtp,adb literal")

    patched_recovery = original_recovery.replace(OLD_LITERAL, NEW_LITERAL, 1)
    patched_cpio = bytearray(original_cpio)
    patched_cpio[start:end] = patched_recovery
    changed = [index for index, pair in enumerate(zip(original_cpio, patched_cpio)) if pair[0] != pair[1]]
    literal_start = start + original_recovery.index(OLD_LITERAL)
    if changed != list(range(literal_start, literal_start + len(OLD_LITERAL))):
        raise ValueError("the patch changed bytes outside the expected literal")

    args.patched_cpio.write_bytes(patched_cpio)
    report = "\n".join(
        (
            f"baseline_cpio_sha256={sha256(original_cpio)}",
            f"patched_cpio_sha256={sha256(patched_cpio)}",
            f"baseline_recovery_sha256={sha256(original_recovery)}",
            f"patched_recovery_sha256={sha256(patched_recovery)}",
            f"target={TARGET}",
            f"target_mode={mode:#o}",
            f"changed_byte_count={len(changed)}",
            f"changed_offset_first={changed[0]:#x}",
            f"changed_offset_last={changed[-1]:#x}",
            "validation_passed=true",
            "",
        )
    )
    if args.report:
        args.report.write_text(report, encoding="utf-8")
    print(report, end="")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
