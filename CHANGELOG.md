# Changelog

All meaningful recovery/device-tree changes in this repository should be
recorded here. Keep the root `README.md` in sync with current recovery status
whenever this file changes.

## 2026-08-07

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
