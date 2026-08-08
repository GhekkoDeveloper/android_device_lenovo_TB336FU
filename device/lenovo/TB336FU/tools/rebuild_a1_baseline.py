#!/usr/bin/env python3
"""Reconstruct the exact tested BinDroid a1 baseline from the tracked CPIO."""

from __future__ import annotations

import argparse
import hashlib
from dataclasses import dataclass
from pathlib import Path


SOURCE_SHA256 = "d4d7a403622abd0ae43d16056e7de6b0edfdc489dbacabfb52b841ce0e1924f5"
OUTPUT_SHA256 = "6fd2dd7a26438baf1d557a0de41a9855e4f5f0d17ea2cdff14dd589ce2977d2d"

OLD_FSTAB = (
    b"/dev/block/by-name/persist /mnt/vendor/persist ext4 "
    b"noatime,nosuid,nodev,noauto_da_alloc,commit=1,nodelalloc "
    b"wait,check,formattable"
)
NEW_FSTAB = (
    b"/dev/block/by-name/persist /persist ext4 "
    b"noatime,nosuid,nodev,noauto_da_alloc,commit=1,nodelalloc "
    b"wait,check,settingsstorage,storage=0,backup=0,canbewiped=0,"
    b'display="Persist Settings",storagename="Persist Settings"'
)
FSTAB_PATHS = {"fstab.mt6835", "fstab.mt8755", "system/etc/recovery.fstab"}

OLD_HOST = b"ro.build.host=Antreas"
NEW_HOST = b"ro.build.host=BinDroid"
OLD_VERSION = b"3.7.1_16-Antreas-TB336FU-alpha"
NEW_VERSION = b"3.7.1_16-BinDroid-TB336FU-a1\0\0"
VERSION_PATHS = {"system/bin/recovery", "system/bin/twrp"}

EXPECTED_FILE_HASHES = {
    "fstab.mt6835": "2f0ae74c9a21d8ed970e2d773a7a6274c065a7351216bdc074aa7e1eafecce81",
    "fstab.mt8755": "2f0ae74c9a21d8ed970e2d773a7a6274c065a7351216bdc074aa7e1eafecce81",
    "prop.default": "8f4ac4c44beef3a73df12166819867a2ba9fa4b9b2da3cde5c1da11fba336883",
    "system/bin/recovery": "ed90173f7cc26453aa132e472dc5f88d9c42b947dbe5bfd22826dee297ac1686",
    "system/bin/twrp": "437ebd1b290599e63b9e16b5ebab6a6989c3f9e2188e7573d4c4ea511e9fce27",
    "system/etc/recovery.fstab": "2f0ae74c9a21d8ed970e2d773a7a6274c065a7351216bdc074aa7e1eafecce81",
}


def sha256(data: bytes) -> str:
    return hashlib.sha256(data).hexdigest()


def align4(value: int) -> int:
    return (value + 3) & ~3


@dataclass(frozen=True)
class Entry:
    header: bytes
    name_bytes: bytes
    name: str
    data: bytes


def parse_newc(archive: bytes) -> list[Entry]:
    entries: list[Entry] = []
    offset = 0
    while offset + 110 <= len(archive):
        header = archive[offset : offset + 110]
        if header[:6] not in (b"070701", b"070702"):
            raise ValueError(f"invalid newc header at {offset:#x}")
        fields = [int(header[6 + index * 8 : 14 + index * 8], 16) for index in range(13)]
        file_size, name_size = fields[6], fields[11]
        name_start = offset + 110
        name_end = name_start + name_size
        name_bytes = archive[name_start:name_end]
        if not name_bytes.endswith(b"\0"):
            raise ValueError(f"unterminated newc name at {offset:#x}")
        name = name_bytes[:-1].decode("utf-8", "strict").removeprefix("./").lstrip("/")
        data_start = align4(name_end)
        data_end = data_start + file_size
        if data_end > len(archive):
            raise ValueError(f"truncated newc entry: {name}")
        entries.append(Entry(header, name_bytes, name, archive[data_start:data_end]))
        offset = align4(data_end)
        if name == "TRAILER!!!":
            if archive[offset:].strip(b"\0"):
                raise ValueError("non-zero bytes follow the newc trailer")
            return entries
    raise ValueError("newc trailer not found")


def replace_once(data: bytes, old: bytes, new: bytes, path: str) -> bytes:
    if data.count(old) != 1:
        raise ValueError(f"{path}: expected exactly one replacement target")
    return data.replace(old, new, 1)


def transform(entry: Entry) -> bytes:
    if entry.name in FSTAB_PATHS:
        return replace_once(entry.data, OLD_FSTAB, NEW_FSTAB, entry.name)
    if entry.name == "prop.default":
        return replace_once(entry.data, OLD_HOST, NEW_HOST, entry.name)
    if entry.name in VERSION_PATHS:
        if len(OLD_VERSION) != len(NEW_VERSION):
            raise AssertionError("version replacement must remain fixed-width")
        return replace_once(entry.data, OLD_VERSION, NEW_VERSION, entry.name)
    return entry.data


def serialize(entries: list[Entry]) -> tuple[bytes, list[str]]:
    output = bytearray()
    changed: list[str] = []
    for inode, entry in enumerate(entries, start=1):
        data = transform(entry)
        if data != entry.data:
            changed.append(entry.name)
        header = bytearray(entry.header)
        header[6:14] = f"{inode:08x}".encode("ascii")
        header[54:62] = f"{len(data):08x}".encode("ascii")
        output.extend(header)
        output.extend(entry.name_bytes)
        output.extend(b"\0" * (align4(len(output)) - len(output)))
        output.extend(data)
        output.extend(b"\0" * (align4(len(output)) - len(output)))
    output.extend(b"\0" * (((len(output) + 511) & ~511) - len(output)))
    return bytes(output), changed


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("source_cpio", type=Path)
    parser.add_argument("output_cpio", type=Path)
    parser.add_argument("--report", type=Path)
    args = parser.parse_args()

    source = args.source_cpio.read_bytes()
    if sha256(source) != SOURCE_SHA256:
        raise ValueError("source CPIO is not the tracked verified TWRP v1.0 reference")

    entries = parse_newc(source)
    output, changed = serialize(entries)
    expected_changed = sorted(EXPECTED_FILE_HASHES)
    if sorted(changed) != expected_changed:
        raise ValueError(f"unexpected changed paths: {changed}")

    output_entries = {entry.name: entry for entry in parse_newc(output)}
    for path, expected_hash in EXPECTED_FILE_HASHES.items():
        actual_hash = sha256(output_entries[path].data)
        if actual_hash != expected_hash:
            raise ValueError(f"{path}: output hash mismatch: {actual_hash}")
    if sha256(output) != OUTPUT_SHA256:
        raise ValueError(f"a1 baseline CPIO hash mismatch: {sha256(output)}")

    args.output_cpio.parent.mkdir(parents=True, exist_ok=True)
    args.output_cpio.write_bytes(output)
    report = "\n".join(
        (
            f"source_cpio_sha256={sha256(source)}",
            f"output_cpio_sha256={sha256(output)}",
            f"entry_count={len(entries) - 1}",
            f"changed_path_count={len(changed)}",
            *(f"changed_path={path}" for path in changed),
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
