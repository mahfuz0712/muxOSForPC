# 8. Initial ISO plan

1. CI builds `.deb`s then the ISO (`build-iso.yml`). Expect several fix iterations: this is the first compile.
2. Boot the ISO in QEMU with OVMF. Check order: GRUB → kernel → greetd auto-login (live user `muxos`) → `mux-session` → `muxwm`.
3. If `eglfs` fails in a VM, fall back to the nested/`QT_QPA_PLATFORM=wayland` path under `cage` to get a visible desktop, then fix KMS separately.
4. Run `mux-install-helper` for real on a **virtual** disk. Boot the result.
5. Only then publish a pre-release ISO labelled *experimental*.
