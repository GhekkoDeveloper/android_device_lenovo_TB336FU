# Changelog

All meaningful recovery/device-tree changes in this repository should be
recorded here. Keep the root `README.md` in sync with current recovery status
whenever this file changes.

## 2026-08-08

- Moved the >50 MB stock/reference binaries out of the Git-tracked tree and
  into an external reference artifact bundle selected by
  `TB336FU_REFERENCE_DIR`. The lightweight branch keeps small provenance files
  and hashes tracked while avoiding future GitHub large-file warnings for
  `boot.img`, stock/reference `vendor_boot` images, and the original TWRP CPIO.
- Updated reference rebuild scripts to fail closed when the external bundle is
  missing or incomplete, and updated verification so plain source-tree checks
  still pass without the bundle.

- Added the a1 reference pipeline for branch `reference/a1-adb-working`. It
  reconstructs the exact a1-persist-clean CPIO from the original TWRP
  reference bundle, applies the proven ADB-only patch, and emits the normalized
  hardware-tested vendor_boot without an external baseline CPIO.
- Added `rebuild_a1_baseline.py`, which parses and serializes newc CPIO while
  preserving order and metadata, applies exactly six reviewed path changes,
  and fails unless the complete output hash is
  `6fd2dd7a26438baf1d557a0de41a9855e4f5f0d17ea2cdff14dd589ce2977d2d`.
- Added `build_reproducible_a1.sh`, which validates the baseline CPIO, ADB CPIO,
  and final vendor_boot hashes. The final image is byte-identical to the
  hardware-tested a1 ADB hybrid with SHA-256
  `bfbcc046cf6edfb0d2eef4f0e722715d178c74df2e9bb2ab2717b9ee2689d929`.
- Documented binary provenance and the distinction between deterministic
  reference reconstruction and a complete upstream TWRP source compilation in
  `REFERENCE-A1.md`.

- Identified the previous full-source a2 runtime-generation mismatch: its key
  binaries targeted Android API 32, while the proven a1 recovery runtime
  targets API 36.
- Completed a clean replacement build from the Android 16/TWRP 16.0 source
  generation (`BP2A.250605.031.A2`) with visible version
  `3.7.1_16-BinDroid-TB336FU-a2`.
- Normalized the RC2 vendor_boot to the proven 67,108,864-byte layout with one
  unnamed PLATFORM fragment. SHA256:
  `3affe2067fda64f9f0fab561cb6cad84dad87ef1308693cfca361c3af150149e`.
- Static validation passed: key runtime components are API 36, all 454 ELF
  files have complete dependency closure, and DTB, bootconfig, page size, and
  ramdisk-table metadata match the proven a1 baseline.
- Hardware-tested RC2 on `vendor_boot_a`. Fastboot transfer and write passed,
  but recovery again looped between a snowy display and the Lenovo splash
  before UI or ADB initialized.
- Classified RC2 as **FAILED - PRE-UI BOOT CYCLE**. Moving to a coherent API 36
  source generation fixed one confirmed defect but did not fix the source-built
  runtime. The proven a1 hybrid remains the current working recovery.
- Restored the hash-verified a1 ADB hybrid to `vendor_boot_a`. Root recovery
  ADB, the a1 version, ADB-only ConfigFS/UDC binding, and a hash-matched
  push/pull test all passed.

## 2026-08-07

- Clean-built and hardware-tested the full-source ADB-only
  `vendor_boot_BinDroid_a2.img` candidate from public commit `a2bc0b2` plus
  isolated packaging corrections and `BinDroid-TB336FU-a2` branding.
- Static validation passed before flashing: the normalized 67,108,864-byte
  image used one unnamed PLATFORM entry, retained the proven DTB and
  bootconfig, packaged 3,625 recovery paths and 229 ELF files, and had zero
  unresolved `DT_NEEDED` dependencies. SHA256:
  `7c385e36bdf22e1603da52d334120438a3c7b1dbfc389cbebafcd243854ab7b6`.
- Classified the full-source a2 candidate as **FAILED - PRE-UI BOOT CYCLE**.
  Hardware alternated between the Lenovo splash and a snowy display; neither
  recovery UI nor ADB initialized.
- Restored the proven `vendor_boot_BinDroid_a2-a1-adb-hybrid.img` to
  `vendor_boot_a`. Root ADB returned in seven seconds, ConfigFS/FunctionFS/UDC
  state and push/pull hashes passed, and the a1 UI was confirmed back.
- Built and hardware-tested `vendor_boot_BinDroid_a2-a1-adb-hybrid.img`
  directly from the verified `a1-persist-clean` recovery CPIO. It changes only
  the single pooled `mtp,adb` literal in the known-working recovery executable
  to zero-padded `adb`, preserving its size, Build ID, dynamic section, and the
  complete a1 runtime.
- Round-trip validation passed: exactly seven contiguous CPIO bytes changed,
  the decompressed payload remains exact stock `.271` plus patched a1 CPIO,
  and DTB, bootconfig, init, properties, libraries, fstab, and SELinux content
  are unchanged.
- Hardware testing succeeded on `vendor_boot_a`: the normal a1 UI and touch
  remained responsive, root recovery ADB and `/tmp` push/pull worked, ConfigFS
  retained `f1 -> ffs.adb`, and UDC stayed bound to `11201000.usb0`. Root ADB
  returned in 20 seconds after reboot-to-recovery and the UI remained usable.
- Added fail-closed `patch_a1_adb_hybrid.py` and `build_a1_adb_hybrid.sh` tools
  to reproduce the tested patch and normalized `.271` vendor_boot image from
  the exact verified `a1-persist-clean` recovery CPIO.
- Ran the controlled coherent-runtime experiment with a clean normal-MTP
  Image A. The normalized 64 MiB vendor_boot retained the baseline DTB and
  bootconfig, used one unnamed PLATFORM entry, and contained the exact stock
  CPIO plus the complete generated recovery CPIO.
- Closed one generated-runtime packaging defect by including the matching
  `libsysutils.so`; final static inspection covered 724 paths and 229 ELF files
  with zero unresolved `DT_NEEDED` dependencies. These experiment changes are
  preserved outside the public source checkout and are not committed here.
- Classified coherent Image A as **FAILED - PRE-UI BOOT CYCLE** after hardware
  testing alternated between the Lenovo splash and a snowy display with no
  recovery ADB. The planned coherent ADB-only Image B was not built or flashed
  because Image A did not pass the mandatory UI gate.
- Restored the hash-verified `a1-persist-clean` image to `vendor_boot_a` and
  physically confirmed responsive TWRP. The mixed executable/library theory is
  not proven; further work must inspect init, SELinux, graphics/HAL, properties,
  and dynamically loaded dependencies before another coherent-build flash.
- Added `TW_EXCLUDE_MTP := true` as the current TB336FU ADB-only development
  direction and removed the contradictory explicit `TW_HAS_MTP` setting.
- Removed the Lenovo `17EF:201C` recovery USB-ID overrides from the default
  source after the isolated property-only hardware test proved that they did
  not restore recovery ADB. The source retains the generated AOSP recovery
  IDs used by the confirmed ADB-only path.
- Built and hardware-tested the single-variable
  `vendor_boot_BinDroid_a2-adb-no-mtp.img` candidate. Excluding MTP prevented
  the destructive `adb -> none -> mtp,adb` transition: root ADB enumerated,
  `ffs.adb` remained linked as `f1`, UDC stayed bound to `11201000.usb0`, and
  shell plus `/tmp` transfers passed across two recovery boots.
- Classified that candidate as **FAILED - RECOVERY REGRESSION** because the
  TWRP UI did not load and the newly compiled `system/bin/recovery` repeatedly
  exited with status 1 behind the Lenovo splash. The image is not usable even
  though it confirms the USB root cause.
- Restored the hash-verified `a1-persist-clean` image only to active
  `vendor_boot_a`. The next build must package a coherent recovery executable
  and matching library set, prove the baseline UI first, and only then compare
  an otherwise identical MTP-excluded build.
- Added the passive `tb336fu-usb-snapshot.sh` recovery diagnostic to the
  source tree. It is manually invoked, finite, read-only, and has no init hook.

## 2026-08-06

- Added `system/bin/tb336fu-usb-snapshot.sh`, a manually invoked, finite,
  read-only recovery diagnostic with no init hook. It captures properties,
  ConfigFS, FunctionFS, UDC availability, `adbd` state, kernel logs, and USB
  role state only after the TWRP UI has loaded.
- Built `vendor_boot_BinDroid_a1-passive-snapshot.img` from the immutable
  `a1-persist-clean` CPIO. All 710 baseline entries remain byte-identical; the
  unreferenced snapshot script is the only added entry. Physical-tablet
  collection completed with normal UI/touch behavior.
- Passive evidence isolated the recovery ADB failure. TWRP starts with `adb`,
  then `TWPartitionManager::Enable_MTP()` selects `none` and `mtp,adb`. The
  `none` ConfigFS trigger clears UDC and `f1`; no active ConfigFS trigger
  handles `mtp,adb`, while the legacy trigger writes missing `android_usb`
  nodes. `adbd` still opens FunctionFS endpoints and sets readiness, but the
  final PID remains `0x0000`, `f1` is absent, UDC is empty, and macOS sees no
  tablet gadget.
- Recommended next single-variable candidate: exclude TWRP MTP so the existing
  ConfigFS `adb` mode remains selected. A ConfigFS MTP implementation is
  intentionally deferred until ADB is proven independently.
- Restored the immutable, hash-verified `a1-persist-clean` image to
  `vendor_boot_a` after passive collection; the physical tablet booted to a
  responsive TWRP UI.
- Added explicit recovery USB properties to `system.prop`: Lenovo VID `17EF`,
  ADB PID `201C`, and recovery fastboot PID `4EE0`.
- Built the single-variable
  `vendor_boot_BinDroid_a2-usb-props-only.img` candidate from the known-good
  `a1-persist-clean` ramdisk. Its recovery CPIO differs in only
  `prop.default`; all active USB/init RC payloads are byte-identical. Hardware
  test result: macOS detected no TB336FU USB gadget and `adb devices` remained
  empty after 60 seconds. The TWRP UI and touch remained stable. The verified
  `a1-persist-clean` image was restored to `vendor_boot_a` afterward.
- Corrected the static-analysis interpretation: the known-good generated
  `prop.default` already contains AOSP recovery IDs `18D1:D001`. The `a2` test
  therefore evaluates replacing those effective IDs with Lenovo `17EF:201C`,
  rather than supplying previously empty properties.
- Replaced the recovery USB overlay's legacy Android USB sysfs triggers with an
  experimental MT6835 configfs ADB flow using Lenovo VID `0x17EF`, ADB PID
  `0x201C`, controller `11201000.usb0`, and FunctionFS `no_disconnect=1`
  mount options observed from Android with root ADB.
- Added `/system/bin/bindroid_recovery_usb_probe.sh`, which writes a
  persist-backed recovery USB diagnostic log and reboots to bootloader after a
  short delay unless `/persist/TWRP/keep-recovery` is present.
- Hardware test result for `vendor_boot_BinDroid_a1_mt6835_adb_probe.img`:
  recovery stayed at the TWRP splash/no ADB, then the fallback returned the
  tablet to bootloader after roughly 110 seconds. The known-good
  `vendor_boot_BinDroid_a1_persist_clean.img` was restored to `vendor_boot_a`.
- Hardware test result for `vendor_boot_BinDroid_a1_bindroid_adbd_probe.img`:
  adding a recovery-local `bindroid_adbd` service did not fix enumeration and
  again left recovery at the splash/no ADB until fallback returned to
  bootloader after roughly 120 seconds. The known-good
  `vendor_boot_BinDroid_a1_persist_clean.img` was restored to `vendor_boot_a`.
- Hardware test result for `vendor_boot_BinDroid_a1_stock_adbd_root_probe.img`:
  using stock recovery `adbd` only with `service.adb.root=1` still produced no
  host-visible recovery ADB. Fallback returned to bootloader after roughly 116
  seconds and the known-good `vendor_boot_BinDroid_a1_persist_clean.img` was
  restored to `vendor_boot_a`.
- After the failed configfs tests, restored the default source
  `init.recovery.usb.rc` to the previous non-configfs overlay and removed the
  persist probe script from the default recovery root. The failed configfs
  images remain documented as diagnostic artifacts, not as the current source
  baseline.
- Hardware test result for `vendor_boot_BinDroid_a1_state_probe.img`: even a
  non-USB-changing background state probe caused host invisibility and did not
  return to bootloader within the host timeout. The user manually rebooted to
  bootloader and the known-good `vendor_boot_BinDroid_a1_persist_clean.img` was
  restored to `vendor_boot_a`. The state-probe hook was removed from the
  default source tree.
- Added root project README for the shared TB336FU recovery/device-tree repo.
- Documented current BinDroid recovery bring-up status, tested images, known
  issues, flashing notes, and development priorities.
- Added repository-local `AGENTS.md` requiring future recovery changes to keep
  both `README.md` and `CHANGELOG.md` updated.
- Added the same recovery documentation rule to the project-level
  `AGENTS.md`.
