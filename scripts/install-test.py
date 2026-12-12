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
disk = f"{out}/disk.qcow2"
subprocess.run(["qemu-img", "create", "-f", "qcow2", disk, "16G"], check=True)
shot = [0]
failed = []

def start(extra, serial=True):
    for p in ("/tmp/qmon.sock", "/tmp/qser.sock"):
        if os.path.exists(p): os.unlink(p)
    shutil.copy(vars_src, f"{out}/vars.fd")
    args = ["qemu-system-x86_64", "-machine", f"q35,accel={accel}", "-m", "4096", "-smp", "2",
            "-drive", f"if=pflash,format=raw,readonly=on,file={ovmf}",
            "-drive", f"if=pflash,format=raw,file={out}/vars.fd",
            "-drive", f"file={disk},if=virtio,format=qcow2",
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
cfg = '{"disk":"/dev/vda","confirmErase":"/dev/vda","hostname":"muxtest","username":"tester","fullname":"Test User","password":"muxtest1","timezone":"UTC","locale":"en_US.UTF-8","keyboard":"us"}'
send(f"echo '{cfg}' > /tmp/c.json; ls /sys/firmware/efi | head -2; lsblk -o NAME,SIZE,TYPE | head\n"); pump(4)
HELPER_CMD = "mux-install-helper"
if helper:
    send("sudo mkdir -p /mnt/h && sudo mount -o ro /dev/disk/by-label/HELPER /mnt/h && sudo cp /mnt/h/mux-install-helper /usr/local/bin/mux-install-helper-new && sudo chmod +x /usr/local/bin/mux-install-helper-new && echo HELPEROK\n"); pump(8)
    HELPER_CMD = "/usr/local/bin/mux-install-helper-new"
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
send("sync; sudo poweroff\n"); time.sleep(10); q.terminate(); q.wait()
if rc != "0": print("INSTALL FAILED"); sys.exit(1)

# ---------------- phase 2: boot the installed disk ----------------
q = start([], serial=False)
time.sleep(100); screenshot()          # firmware + grub + boot
time.sleep(60); screenshot()           # greeter expected
typ("tester"); mon("sendkey ret"); time.sleep(3); screenshot()
typ("muxtest1"); mon("sendkey ret"); time.sleep(45); screenshot()   # desktop expected
time.sleep(10); screenshot()
q.terminate()
print("done; judge results from screenshots")
