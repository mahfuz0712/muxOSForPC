#!/usr/bin/env python3
"""Install muxOS from the live ISO onto a blank virtual disk in QEMU (UEFI), then boot the installed disk
and try to log in through the greeter. Usage: install-test.py <iso> <outdir>
Outputs: <outdir>/install.log (helper output), <outdir>/shot-N.png, <outdir>/serial.log, exit code 1 on failure.
"""
import glob, os, re, shutil, socket, subprocess, sys, time

iso, out = sys.argv[1], sys.argv[2]
os.makedirs(out, exist_ok=True)
ovmf = "/usr/share/OVMF/OVMF_CODE_4M.fd"
vars_src = "/usr/share/OVMF/OVMF_VARS_4M.fd"
if not os.path.exists(ovmf):
    ovmf = sorted(glob.glob("/usr/share/OVMF/OVMF_CODE*.fd"))[0]
    vars_src = sorted(glob.glob("/usr/share/OVMF/OVMF_VARS*.fd"))[0]
accel = "kvm" if os.access("/dev/kvm", os.W_OK) else "tcg"
MODE = os.environ.get("MODE", "erase")          # erase | alongside (fake Windows disk)
disk = f"{out}/disk.qcow2" if MODE == "erase" else f"{out}/disk.raw"
DISKFMT = "qcow2" if MODE == "erase" else "raw"
WIN_SUMS = ""
if MODE == "erase":
    subprocess.run(["qemu-img", "create", "-f", "qcow2", disk, "16G"], check=True)
else:
    # Fake "Windows" disk: ESP with a dummy bootmgfw.efi, NTFS C: with data, small NTFS recovery partition at the end.
    def sh(c): subprocess.run(c, shell=True, check=True)
    sh(f"truncate -s 40G {disk}")
    sh(f"sudo parted -s {disk} mklabel gpt mkpart ESP fat32 1MiB 101MiB set 1 esp on "
       f"mkpart BasicData ntfs 101MiB 36000MiB mkpart Recovery ntfs 36000MiB 36800MiB set 3 msftres on")
    dev = subprocess.check_output(f"sudo losetup -fP --show {disk}", shell=True, text=True).strip()
    try:
        sh(f"sudo mkfs.vfat -F32 -n SYSTEM {dev}p1"); sh(f"sudo mkntfs -Q -L Windows {dev}p2"); sh(f"sudo mkntfs -Q -L Recovery {dev}p3")
        sh("sudo mkdir -p /mnt/fw /mnt/fe")
        sh(f"sudo mount -t ntfs-3g {dev}p2 /mnt/fw && sudo mount {dev}p1 /mnt/fe")
        sh("sudo mkdir -p /mnt/fe/EFI/Microsoft/Boot /mnt/fw/Windows/System32 /mnt/fw/Users/test")
        sh("sudo head -c 2M /dev/urandom | sudo tee /mnt/fe/EFI/Microsoft/Boot/bootmgfw.efi >/dev/null")
        sh("sudo dd if=/dev/urandom of=/mnt/fw/Windows/System32/fake.dll bs=1M count=768 status=none")
        sh("echo 'my important windows document' | sudo tee /mnt/fw/Users/test/doc.txt >/dev/null")
        WIN_SUMS = subprocess.check_output("cd /mnt/fw && sudo sha256sum Windows/System32/fake.dll Users/test/doc.txt && cd /mnt/fe && sudo sha256sum EFI/Microsoft/Boot/bootmgfw.efi", shell=True, text=True)
        open(f"{out}/windows.sha256", "w").write(WIN_SUMS)
        sh("sudo umount /mnt/fw /mnt/fe")
    finally:
        subprocess.run(f"sudo losetup -d {dev}", shell=True)
    sh(f"sudo chown $(id -u) {disk}")
    print("fake Windows disk ready:\n" + WIN_SUMS, flush=True)
shot = [0]
failed = []

def start(extra, serial=True):
    for p in ("/tmp/qmon.sock", "/tmp/qser.sock"):
        if os.path.exists(p): os.unlink(p)
    if not os.path.exists(f"{out}/vars.fd"): shutil.copy(vars_src, f"{out}/vars.fd")  # keep NVRAM between phases
    args = ["qemu-system-x86_64", "-machine", f"q35,accel={accel}", "-m", "4096", "-smp", "2",
            "-drive", f"if=pflash,format=raw,readonly=on,file={ovmf}",
            "-drive", f"if=pflash,format=raw,file={out}/vars.fd",
            "-drive", f"file={disk},if=virtio,format={DISKFMT}",
            "-vga", "virtio", "-display", "none", "-device", "qemu-xhci", "-device", "usb-tablet",
            "-monitor", "unix:/tmp/qmon.sock,server,nowait"] + extra
    if serial: args += ["-serial", "unix:/tmp/qser.sock,server,nowait"]
    p = subprocess.Popen(args); time.sleep(3); return p

def mon(cmd):
    s = socket.socket(socket.AF_UNIX); s.connect("/tmp/qmon.sock"); s.settimeout(2)
    try: s.recv(4096)
    except Exception: pass
    s.sendall((cmd + "\n").encode()); time.sleep(0.6); s.close()

def screenshot():
    shot[0] += 1
    ppm = f"{out}/shot-{shot[0]}.ppm"
    mon(f"screendump {ppm}")
    if os.path.exists(ppm):
        subprocess.run(["convert", ppm, f"{out}/shot-{shot[0]}.png"]); os.unlink(ppm)

def typ(text):
    names = {" ": "spc", ".": "dot", "-": "minus", "/": "slash"}
    for c in text:
        mon("sendkey " + names.get(c, c)); time.sleep(0.15)

# ---------------- phase 1: install from the live ISO ----------------
# Optional: HELPER=<path> tests a newer mux-install-helper than the one baked into the ISO (shipped on a tiny USB stick).
helper = os.environ.get("HELPER")
extra = ["-cdrom", iso, "-boot", "d"]
if helper:
    img = f"{out}/helper.img"
    subprocess.run(["truncate", "-s", "8M", img], check=True)
    subprocess.run(["mkfs.vfat", "-n", "HELPER", img], check=True, stdout=subprocess.DEVNULL)
    subprocess.run(["mcopy", "-i", img, helper, "::mux-install-helper"], check=True)
    extra += ["-drive", f"file={img},if=none,id=hlp,format=raw", "-device", "usb-storage,drive=hlp"]
q = start(extra)
ser = socket.socket(socket.AF_UNIX); ser.connect("/tmp/qser.sock"); ser.settimeout(1)
log = open(f"{out}/serial.log", "wb"); buf = [b""]
def pump(sec):
    end = time.time() + sec
    while time.time() < end:
        try:
            d = ser.recv(65536)
            if not d: break
            log.write(d); log.flush(); buf[0] += d
        except socket.timeout: pass
def wait_for(text, timeout):
    end = time.time() + timeout
    while time.time() < end:
        pump(1)
        if text.encode() in buf[0]: buf[0] = b""; return True
    return False
def send(s): ser.sendall(s.encode())

if not wait_for("login:", 480): print("live login prompt: NOT reached"); screenshot(); q.terminate(); sys.exit(1)
send("muxos\n"); wait_for("Password", 20); send("live\n"); time.sleep(8); pump(3)
if MODE == "erase":
    cfg = '{"disk":"/dev/vda","confirmErase":"/dev/vda","hostname":"muxtest","username":"tester","fullname":"Test User","password":"muxtest1","timezone":"UTC","locale":"en_US.UTF-8","keyboard":"us"}'
else:
    cfg = '{"disk":"/dev/vda","mode":"alongside","windowsPartition":"/dev/vda2","espPartition":"/dev/vda1","shrinkMiB":24576,"hostname":"muxtest","username":"tester","fullname":"Test User","password":"muxtest1","timezone":"UTC","locale":"en_US.UTF-8","keyboard":"us"}'
send(f"echo '{cfg}' > /tmp/c.json; ls /sys/firmware/efi | head -2; lsblk -o NAME,SIZE,TYPE | head\n"); pump(4)
HELPER_CMD = "mux-install-helper"
if helper:
    send("sudo mkdir -p /mnt/h && sudo mount -o ro /dev/disk/by-label/HELPER /mnt/h && sudo cp /mnt/h/mux-install-helper /usr/local/bin/mux-install-helper-new && sudo chmod +x /usr/local/bin/mux-install-helper-new && echo HELPEROK\n"); pump(8)
    HELPER_CMD = "/usr/local/bin/mux-install-helper-new"
if MODE == "alongside":
    buf[0] = b""
    send(f"sudo {HELPER_CMD} --probe-min /dev/vda2; echo @@PROBEEND@@\n"); wait_for("@@PROBEEND@@\r\n", 60); pump(1)
    print("probe:", buf[0].decode(errors="replace")[-400:], flush=True)
send(f"(sudo {HELPER_CMD} --config /tmp/c.json > /tmp/inst.log 2>&1; echo RCDONE:$? >> /tmp/inst.log) &\n"); pump(2)
t0 = time.time(); last = ""; rc = None
while time.time() - t0 < 1500:
    buf[0] = b""
    send("echo @@T@@; tail -n 3 /tmp/inst.log | tr '\\n' '|'; echo; echo @@E@@\n"); pump(15)
    txt = buf[0].decode(errors="replace").replace("\r", "")
    m = re.search(r"RCDONE:(\d+)", txt.split("@@T@@")[-1])
    if m:
        rc = m.group(1); break
    cur = txt.split("@@T@@")[-1][:200].strip()
    if cur != last: print(int(time.time() - t0), "s:", cur.replace("\n", " "), flush=True); last = cur
buf[0] = b""
send("grep -v 'Reading database' /tmp/inst.log | tail -n 40; echo @@DONE@@\n"); pump(6)
open(f"{out}/install.log", "w").write(buf[0].decode(errors="replace"))
print(buf[0].decode(errors="replace")[-3000:])
print("helper rc:", rc)
screenshot()
# Enable a serial login on the installed system (test-only, done from the live session) so it can be inspected.
ROOTDEV = "/dev/vda2" if MODE == "erase" else "/dev/vda4"
send(f"sudo mkdir -p /mnt/t && sudo mount {ROOTDEV} /mnt/t && sudo mkdir -p /mnt/t/etc/systemd/system/getty.target.wants && "
     "sudo ln -sf /lib/systemd/system/serial-getty@.service /mnt/t/etc/systemd/system/getty.target.wants/serial-getty@ttyS0.service && "
     "sudo mkdir -p /mnt/t/var/log/journal && sudo umount /mnt/t && echo SERIALOK\n"); pump(10)
send("sync; sudo poweroff\n"); time.sleep(10); q.terminate(); q.wait()
if rc != "0": print("INSTALL FAILED"); sys.exit(1)

# ---------------- phase 2: boot the installed disk ----------------
q = start([])
ser = socket.socket(socket.AF_UNIX); ser.connect("/tmp/qser.sock"); ser.settimeout(1)
log = open(f"{out}/serial2.log", "wb"); buf[0] = b""
time.sleep(120); screenshot()
got = wait_for("login:", 300)
print("installed system serial login prompt:", got, flush=True)
report = open(f"{out}/installed-report.txt", "w")
if got:
    send("tester\n"); wait_for("Password", 20); send("muxtest1\n"); time.sleep(6); pump(3)
    S = "echo muxtest1 | sudo -S "
    for line in ["id", "cat /etc/hostname", "systemctl is-system-running; systemctl --failed --no-legend | head -15",
                 S + "journalctl -b -u greetd --no-pager | tail -25", "loginctl list-sessions --no-legend",
                 "ls /dev/dri; ls /boot | head; lsblk -o NAME,FSTYPE,LABEL,MOUNTPOINT | head -12",
                 "dpkg -l | grep -c -E 'live-boot|live-config|live-tools'", "ls ~/.local/state/mux 2>&1; tail -15 ~/.local/state/mux/session.log 2>&1",
                 "cat /etc/greetd/config.toml"] + ([
                 S + "mount -t ntfs-3g -o ro /dev/vda2 /mnt && ls /mnt && " + " && ".join(
                     f"(cd /mnt && echo '{l}' | sha256sum -c)" for l in WIN_SUMS.splitlines() if not l.split()[-1].startswith("EFI")),
                 S + "umount /mnt; " + S + "ls /boot/efi/EFI; " + S + "sha256sum /boot/efi/EFI/Microsoft/Boot/bootmgfw.efi; echo expected " + [l for l in WIN_SUMS.splitlines() if "bootmgfw" in l][0].split()[0],
                 S + "grep -i -E \"menuentry .*(windows|muxOS)\" /boot/grub/grub.cfg | cut -c1-120",
                 S + "efibootmgr | head -8", S + "os-prober; echo osprober-rc=$?", "lsblk -o NAME,SIZE,FSTYPE,LABEL | head -12"] if MODE == "alongside" else []):
        buf[0] = b""
        send(f"echo '###'; {{ {line} ; }} 2>&1 | cut -c1-200; echo @@END@@\n")
        t0 = time.time()
        while buf[0].count(b"@@END@@\r\n") < 2 and time.time() - t0 < 40: pump(1)
        report.write(buf[0].decode(errors="replace").replace("\r", "") + "\n"); report.flush()
report.close()
print(open(f"{out}/installed-report.txt").read()[:9000])
time.sleep(5); screenshot()
# Greeter login through the keyboard: first a wrong password (must show an error and recover), then the right one.
typ("wrongpw"); mon("sendkey ret"); time.sleep(6); screenshot()
typ("muxtest1"); mon("sendkey ret"); time.sleep(50); screenshot()
if got:
    S = "echo muxtest1 | sudo -S "
    report = open(f"{out}/installed-report2.txt", "w")
    for line in ["loginctl list-sessions --no-legend", S + "journalctl -b -u greetd --no-pager | tail -15",
                 "pgrep -a 'wayfire|mux-shell|swayidle' | cut -c1-100", "tail -25 /home/tester/.local/state/mux/session.log 2>&1", "systemctl is-system-running"]:
        buf[0] = b""
        send(f"echo '###'; {{ {line} ; }} 2>&1 | cut -c1-200; echo @@END@@\n")
        t0 = time.time()
        while buf[0].count(b"@@END@@\r\n") < 2 and time.time() - t0 < 40: pump(1)
        report.write(buf[0].decode(errors="replace").replace("\r", "") + "\n"); report.flush()
    report.close()
    print(open(f"{out}/installed-report2.txt").read()[:9000])
q.terminate()
print("done; judge results from screenshots")
