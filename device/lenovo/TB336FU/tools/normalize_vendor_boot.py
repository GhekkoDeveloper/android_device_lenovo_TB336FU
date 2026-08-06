#!/usr/bin/env python3
"""Normalize TB336FU vendor_boot v4 to Lenovo's proven ramdisk layout.

The stock 271 image and the proven TWRP v1.0 image both use exactly one
unnamed PLATFORM table entry. The working TWRP payload is one LZ4-legacy
stream containing two concatenated newc CPIO archives:

    stock platform CPIO + TWRP recovery CPIO

AOSP/TWRP commonly emits separate PLATFORM and RECOVERY fragments instead.
This program decompresses the fragments, concatenates their CPIO archives in
platform-then-recovery order, recompresses them as one LZ4-legacy stream, and
writes one unnamed PLATFORM entry.
"""
from __future__ import annotations
import argparse, hashlib, struct, sys
from dataclasses import dataclass
from pathlib import Path
import lz4.block

MAGIC = b"VNDRBOOT"
LZ4_LEGACY = b"\x02\x21\x4c\x18"
PLATFORM, RECOVERY, DLKM = 1, 2, 3
BLOCK = 8 * 1024 * 1024

def align(n: int, a: int) -> int:
    return (n + a - 1) // a * a

@dataclass
class Entry:
    size: int
    offset: int
    kind: int
    name: str
    board_id: bytes
    payload: bytes

@dataclass
class Image:
    header: bytearray
    page: int
    header_size: int
    dtb: bytes
    bootconfig: bytes
    entry_size: int
    entries: list[Entry]

    @classmethod
    def load(cls, path: Path) -> "Image":
        d = path.read_bytes()
        if d[:8] != MAGIC:
            raise ValueError("not a vendor_boot image")
        version, page = struct.unpack_from("<II", d, 8)
        if version != 4:
            raise ValueError(f"vendor_boot header v{version}; expected v4")
        ramdisk_size = struct.unpack_from("<I", d, 24)[0]
        header_size = struct.unpack_from("<I", d, 2096)[0]
        dtb_size = struct.unpack_from("<I", d, 2100)[0]
        table_size, count, entry_size, bootconfig_size = struct.unpack_from("<IIII", d, 2112)
        roff = align(header_size, page)
        doff = align(roff + ramdisk_size, page)
        toff = align(doff + dtb_size, page)
        boff = align(toff + table_size, page)
        blob = d[roff:roff + ramdisk_size]
        entries = []
        for i in range(count):
            r = d[toff + i * entry_size:toff + (i + 1) * entry_size]
            if len(r) < 108:
                raise ValueError("truncated ramdisk table")
            size, off, kind = struct.unpack_from("<III", r, 0)
            name = r[12:44].split(b"\0", 1)[0].decode("utf-8", "replace")
            entries.append(Entry(size, off, kind, name, r[44:108], blob[off:off + size]))
        return cls(bytearray(d[:header_size]), page, header_size,
                   d[doff:doff + dtb_size], d[boff:boff + bootconfig_size],
                   entry_size, entries)

def lz4_legacy_decompress(data: bytes) -> bytes:
    if not data:
        return b""
    if data.startswith(b"070701"):
        return data
    if not data.startswith(LZ4_LEGACY):
        raise ValueError(f"unsupported ramdisk compression: {data[:8].hex()}")
    p = 4
    out = bytearray()
    while p < len(data):
        if p + 4 > len(data):
            raise ValueError("truncated LZ4 block header")
        size = struct.unpack_from("<I", data, p)[0]
        p += 4
        if size == 0:
            break
        if p + size > len(data):
            raise ValueError("truncated LZ4 block")
        out.extend(lz4.block.decompress(data[p:p + size], uncompressed_size=BLOCK))
        p += size
    return bytes(out)

def lz4_legacy_compress(data: bytes) -> bytes:
    out = bytearray(LZ4_LEGACY)
    for p in range(0, len(data), BLOCK):
        block = lz4.block.compress(data[p:p + BLOCK], mode="high_compression",
                                   compression=12, store_size=False)
        out.extend(struct.pack("<I", len(block)))
        out.extend(block)
    return bytes(out)

def rebuild(img: Image, merged: bytes, output: Path, partition_size: int) -> None:
    header = bytearray(img.header)
    struct.pack_into("<I", header, 24, len(merged))
    struct.pack_into("<IIII", header, 2112, img.entry_size, 1,
                     img.entry_size, len(img.bootconfig))
    record = bytearray(img.entry_size)
    struct.pack_into("<III", record, 0, len(merged), 0, PLATFORM)
    out = bytearray(header)
    out += b"\0" * (align(len(out), img.page) - len(out))
    out += merged
    out += b"\0" * (align(len(out), img.page) - len(out))
    out += img.dtb
    out += b"\0" * (align(len(out), img.page) - len(out))
    out += record
    out += b"\0" * (align(len(out), img.page) - len(out))
    out += img.bootconfig
    if len(out) > partition_size:
        raise ValueError(f"output {len(out)} exceeds partition {partition_size}")
    out += b"\0" * (partition_size - len(out))
    output.write_bytes(out)

def inspect(path: Path) -> None:
    img = Image.load(path)
    print(f"file={path}")
    print(f"size={path.stat().st_size}")
    print(f"sha256={hashlib.sha256(path.read_bytes()).hexdigest()}")
    print(f"page_size={img.page}")
    print(f"dtb_size={len(img.dtb)}")
    print(f"entries={len(img.entries)}")
    for i, e in enumerate(img.entries):
        label = {1:"PLATFORM",2:"RECOVERY",3:"DLKM"}.get(e.kind,str(e.kind))
        print(f"  [{i}] type={label} name={e.name!r} size={e.size} offset={e.offset}")

def main() -> int:
    ap = argparse.ArgumentParser()
    sub = ap.add_subparsers(dest="cmd", required=True)
    p = sub.add_parser("info"); p.add_argument("image", type=Path)
    p = sub.add_parser("normalize")
    p.add_argument("input", type=Path); p.add_argument("output", type=Path)
    p.add_argument("--partition-size", type=int, default=67108864)
    p = sub.add_parser("reference")
    p.add_argument("stock", type=Path); p.add_argument("recovery_cpio", type=Path)
    p.add_argument("output", type=Path); p.add_argument("--partition-size", type=int, default=67108864)
    a = ap.parse_args()
    if a.cmd == "info": inspect(a.image); return 0
    if a.cmd == "reference":
        img = Image.load(a.stock)
        if len(img.entries) != 1:
            raise ValueError("stock image must have one ramdisk entry")
        stock_cpio = lz4_legacy_decompress(img.entries[0].payload)
        recovery = a.recovery_cpio.read_bytes()
        if not stock_cpio.startswith(b"070701") or not recovery.startswith(b"070701"):
            raise ValueError("reference inputs are not newc CPIO archives")
        merged = lz4_legacy_compress(stock_cpio + recovery)
        rebuild(img, merged, a.output, a.partition_size)
        inspect(a.output); return 0
    img = Image.load(a.input)
    ordered = sorted((e for e in img.entries if e.size > 16),
                     key=lambda e: ({PLATFORM:0, RECOVERY:1, DLKM:2}.get(e.kind,9), e.offset))
    cpios = []
    for e in ordered:
        cpio = lz4_legacy_decompress(e.payload)
        if not cpio.startswith(b"070701"):
            raise ValueError(f"fragment {e.name!r} does not decode to newc CPIO")
        cpios.append(cpio)
        print(f"use type={e.kind} name={e.name!r}: compressed={len(e.payload)} cpio={len(cpio)}")
    if not cpios:
        raise ValueError("no usable ramdisk fragments")
    merged = lz4_legacy_compress(b"".join(cpios))
    rebuild(img, merged, a.output, a.partition_size)
    inspect(a.output)
    return 0

if __name__ == "__main__":
    try:
        raise SystemExit(main())
    except Exception as exc:
        print(f"error: {exc}", file=sys.stderr)
        raise SystemExit(1)
