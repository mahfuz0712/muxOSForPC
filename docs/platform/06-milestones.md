# 6. Milestones

| # | Milestone | Done when |
|---|---|---|
| 1 | **Bootable desktop ISO** | CI builds ISO; boots in QEMU/OVMF to greeter → muxwm; apps start |
| 2 | Boot Manager v1 | MUX-themed GRUB, os-prober entries, tested in VM with a Windows image present |
| 3 | Live USB | boot menu entries, persistence partition works, integrity check |
| 4 | Recovery Environment v1 | boots independently, Command Prompt + Startup Repair work in VM |
| 5 | Installer v1 | erase-disk install boots in VM; alongside-OS in VM with Windows image |
| 6 | Recovery features | restore/backup, disk tools, network, account recovery |
| 7 | Media Creation Tool | writes verified ISO + persistence on Windows and Linux |
| 8 | Hardening | Secure Boot attempt, hardware matrix, docs, release |

Each milestone closes only with working code and a reproducible test.
