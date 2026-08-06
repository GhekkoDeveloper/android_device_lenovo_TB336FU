# AGENTS.md - TB336FU Recovery Repository

This file applies to this repository and all descendants.

## Documentation Requirements

Update the repository-root `README.md` and `CHANGELOG.md` whenever recovery
behavior, build scripts, device-tree files, ramdisk overlays, fstab entries,
tested images, flashing instructions, known issues, or validation status
change.

- Keep `README.md` aligned with the current practical state of the recovery.
- Record every meaningful recovery change in `CHANGELOG.md` with a date,
  concise summary, and any important test result or limitation.
- Do not push recovery changes without checking whether both files need updates.

## Safety

Treat this tree as experimental recovery bring-up work. Preserve rollback
images, document tested firmware/slot/image hashes, and never imply hardware
validation that has not actually happened.
