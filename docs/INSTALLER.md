# Installer (v0.1)

Scope: **erase a whole disk**, GPT, UEFI only: 512 MiB EFI System Partition (FAT32) + ext4 root, GRUB (NVRAM entry `MUXOS`
plus removable fallback path). Not supported yet: installing alongside Windows, manual partitioning, BIOS boot,
recovery partition, Secure Boot. See [platform/](platform/) for the full plan.

Safety gates in `installer/helper/mux-install-helper`: runs as root via polkit (`org.muxos.installer`); disk path must match
`/dev/(sdX|vdX|nvmeXnY|mmcblkN)`; the config must repeat the disk path as confirmation; refuses the live medium and any disk
with mounted partitions; UEFI required. `--dry-run` prints every command without executing.
The GUI itself requires a separate explicit "erase" confirmation.
