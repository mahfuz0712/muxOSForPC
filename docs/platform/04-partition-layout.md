# 4. Partition layout proposal

## Dedicated disk (GPT, UEFI)
| # | Size | Type | FS | Label | Purpose |
|---|---|---|---|---|---|
| 1 | 512 MiB | EFI System | FAT32 | `MUXOS-ESP` | GRUB + bootloader (NVRAM entry `MUXOS`, fallback `\EFI\BOOT\BOOTX64.EFI`) |
| 2 | ≥ 1 GiB (proposal; **measure**) | Linux | ext4 | `MUXOS-RECOVERY` | recovery kernel, initramfs, rootfs |
| 3 | rest | Linux | ext4 (btrfs later) | `muxos-root` | system + home |

v0.1 implements only 1 + 3 (no recovery partition). The spec's 500 MiB recovery size is **not assumed sufficient**:
a Debian kernel + initramfs is ~100 MB and a minimal Qt recovery userspace is several hundred MB. The real minimum will be
measured when the recovery image exists and reported; the partition must not be silently undersized.

## Alongside Windows 11 (planned)
* Windows partitions are shrunk only via the NTFS tools after a clean-shutdown check; **Fast Startup/hibernation must be off**
  (the installer warns; the Media Creation Tool prints the same advisory).
* Windows ESP is mounted read-only and never written. muxOS creates its **own** ESP (and recovery) in the freed space.
* Windows RE / OEM recovery partitions (type GUID `DE94BBA4-…`, OEM) are excluded from every operation.
* Boot order is not changed unless the user asks; `MUXOS` NVRAM entry plus a fallback path are created.
* GRUB gets a Windows entry through os-prober (chainload of the Windows boot manager on its own ESP).
