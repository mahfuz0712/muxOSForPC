# Installer

UEFI only. Two modes, chosen on the second page of the installer:

| Mode | What it does |
|---|---|
| **Erase a disk** | Wipes the chosen disk. GPT, 512 MiB EFI System Partition (FAT32) + ext4 root. GRUB gets an NVRAM entry `MUXOS` plus the removable fallback path. |
| **Alongside Windows** | Shrinks the Windows NTFS partition, creates the muxOS root (ext4) in the freed space and **reuses the existing EFI System Partition without formatting it**. GRUB is installed as `\EFI\MUXOS`, `os-prober` adds the Windows entry, and the boot menu (5 s) lets you pick. The removable fallback path is not touched. |

Wizard pages: Welcome → Type → Disk (→ Size for "alongside") → Location (time zone, language, keyboard layout) → Account
(name, user name, computer name, password) → Summary (explicit confirmation) → Install → Done.

## Alongside Windows: requirements and limits

* Windows must be a UEFI install (the disk needs an EFI System Partition). BIOS/MBR Windows is not supported.
* The Windows partition must be plain NTFS. **BitLocker-encrypted drives are refused.**
* Windows must be shut down completely. Fast Startup / hibernation leave NTFS "dirty"; the helper detects this
  (`ntfsresize --info`) and asks you to shut Windows down fully before continuing.
* muxOS gets at least 20 GiB; Windows keeps its used space plus 1 GiB headroom. The helper computes the real limit with
  `ntfsresize --info`, so the size slider cannot offer more than is safe.
* Only the partition directly holding Windows (`C:`) is resized, and only if it starts on a 1 MiB boundary.
* `ntfsresize` schedules a Windows disk check at the next Windows boot; that is normal.
* **Back up first.** Resizing is safe when it completes, but a power cut during the resize can damage the Windows partition.
* Windows may later reset the UEFI boot order. If the muxOS menu disappears, select "MUXOS" in the firmware boot menu.
* Secure Boot is not supported: GRUB here is not signed. Turn Secure Boot off in the firmware, or do not use this yet.

## Helper

`installer/helper/mux-install-helper` runs as root through polkit (`org.muxos.installer`). Safety gates: partition and disk
paths must match `/dev/(sdX|vdX|nvmeXnY|mmcblkN)`; erase mode needs the confirmation to repeat the disk path; the live medium
and (in erase mode) any disk with mounted partitions are refused; alongside mode checks that both partitions are on the chosen disk,
that the filesystem types are NTFS and FAT, that the ESP has the EFI GUID, and that the resize leaves enough room.
`--dry-run` prints every command without executing; `--probe-min <partition>` prints the smallest size the NTFS can shrink to.

## Tested

See [STATUS.md](STATUS.md) for what has actually been run (QEMU only; no real hardware).

## Getting the ISO onto a USB stick

The ISO is iso-hybrid: a raw copy to the whole USB device boots (UEFI). Until the MUX Media Creation Tool can write
(see the `muxMediaCreationTool` repo), use Rufus in **DD Image mode**, balenaEtcher, or on Linux
`sudo dd if=muxos-*.iso of=/dev/sdX bs=4M conv=fsync status=progress` (double-check `sdX`, it is erased).
Verify the download first with the `.sha256` file. Publishing is done by the manual `Release ISO` workflow.
