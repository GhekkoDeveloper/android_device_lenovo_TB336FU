# Changelog

## Complete audit build — 2026-07-23

- Rebased the tree on the actual uploaded stock 271 and working TWRP v1.0 images.
- Corrected the device path to `device/lenovo/TB336FU` consistently.
- Removed duplicate and legacy header-v0 offset settings from BoardConfig.
- Corrected the misspelled brightness variable.
- Added the exact stock DTBO image and measured partition sizes.
- Added exact working recovery fstab, init scripts, and module metadata.
- Added source-build normalization that merges decompressed CPIO archives and
  recompresses them into one unnamed PLATFORM vendor ramdisk entry.
- Added a reproducible known-good reference-image builder.
- Added stock/reference hashes and validation tooling.
