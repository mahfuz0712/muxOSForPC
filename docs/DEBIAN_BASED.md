# muxOS is based on Debian

muxOS is a **Debian derivative**, in the same way Kali Linux and Ubuntu are:

* Base: **Debian 13 "trixie"**, `amd64`, built with Debian's `live-build`.
* Package manager: `apt` / `dpkg` with Debian's repositories (main, contrib, non-free, non-free-firmware).
* Kernel, libc, systemd, firmware: Debian's packages, unmodified.
* `/etc/os-release` says `ID=muxos` and `ID_LIKE=debian`, with `DEBIAN_CODENAME=trixie`, so tools that
  understand Debian derivatives treat muxOS as Debian.

## What muxOS adds
* Desktop: `muxwm` (Qt Wayland compositor + shell), `mux-greeter` (login), lock screen themes.
* Apps: Files, Terminal, Notepad, Calculator, Settings, Installer.
* Branding: package `muxos-branding` (diverts Debian's os-release/issue/lsb-release; GRUB shows "muxOS").
* Installer and ISO definition.

## What muxOS does not do
* It does not fork Debian's base packages. Our packages live alongside them and can be installed on plain
  Debian with `apt install ./muxos-desktop_*.deb`.
* Debian's trademarks and logos are not used for muxOS branding; Debian's own packages keep their licenses.
* Debian's default wallpapers (`desktop-base`) are kept out of the image via an apt pin; they stay available from apt.
