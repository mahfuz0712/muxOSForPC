# 7. Risk analysis

| Risk | Impact | Mitigation |
|---|---|---|
| Nothing has been compiled/run yet | high | CI first; fix loop; VM boot test before any claim |
| `eglfs` KMS session on varied GPUs/permissions | high | nested-first dev; test NVIDIA/AMD/Intel in VMs and on hardware; consider a wlroots-based fallback compositor |
| No XWayland → many apps unavailable | high | `xwayland-satellite`; document the limitation |
| Qt Wayland Compositor GPL-3 | medium | whole project GPL-3+ (done) |
| Damaging a user's Windows install | critical | own ESP, read-only Windows ESP, dry-run, typed confirmation, VM tests; no "alongside" feature before it is tested with real Windows images |
| Secure Boot | high | not claimed; reuse Debian shim/GRUB chain later |
| Recovery partition too small | medium | measure real size; do not hardcode 500 MB |
| ISO > 2 GiB for releases | low | external hosting |
| Rufus is Windows-only | medium | separate Linux implementation |
| Runner disk/time limits on ISO builds | medium | slim package lists; cache |
