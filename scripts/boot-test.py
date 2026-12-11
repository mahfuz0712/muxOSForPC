#!/usr/bin/env python3
"""Boot a muxOS ISO headless in QEMU (UEFI/OVMF), log in on the serial console, run diagnostic commands,
and take screenshots. Usage: boot-test.py <iso> <outdir> [guest-commands-file]
Outputs: <outdir>/guest-report.txt, <outdir>/shot-N.png, <outdir>/serial.log
"""
import glob, os, socket, subprocess, sys, time

iso, out = sys.argv[1], sys.argv[2]
cmds_file = sys.argv[3] if len(sys.argv) > 3 else os.path.join(os.path.dirname(__file__), "guest-commands.txt")
os.makedirs(out, exist_ok=True)
ovmf = "/usr/share/OVMF/OVMF_CODE_4M.fd"
if not os.path.exists(ovmf):
    ovmf = sorted(glob.glob("/usr/share/OVMF/OVMF_CODE*.fd"))[0]
accel = "kvm" if os.access("/dev/kvm", os.W_OK) else "tcg"
print("accel", accel, flush=True)
for p in ("/tmp/qmon.sock", "/tmp/qser.sock"):
    if os.path.exists(p): os.unlink(p)
q = subprocess.Popen(["qemu-system-x86_64", "-machine", f"q35,accel={accel}", "-m", "4096", "-smp", "2",
    "-drive", f"if=pflash,format=raw,readonly=on,file={ovmf}", "-cdrom", iso, "-boot", "d",
    "-vga", "virtio", "-display", "none",
    "-serial", "unix:/tmp/qser.sock,server,nowait", "-monitor", "unix:/tmp/qmon.sock,server,nowait"])
time.sleep(3)

def mon(cmd):
    s = socket.socket(socket.AF_UNIX); s.connect("/tmp/qmon.sock"); s.settimeout(2)
    try: s.recv(4096)
    except Exception: pass
    s.sendall((cmd + "\n").encode()); time.sleep(0.8); s.close()

shot = [0]
def screenshot():
    shot[0] += 1
    ppm = f"{out}/shot-{shot[0]}.ppm"
    mon(f"screendump {ppm}")
    if os.path.exists(ppm):
        subprocess.run(["convert", ppm, f"{out}/shot-{shot[0]}.png"]); os.unlink(ppm)

ser = socket.socket(socket.AF_UNIX); ser.connect("/tmp/qser.sock"); ser.settimeout(1)
log = open(f"{out}/serial.log", "wb")
buf = b""
def pump(seconds):
    global buf
    end = time.time() + seconds
    while time.time() < end:
        try:
            d = ser.recv(65536)
            if not d: break
            log.write(d); log.flush(); buf += d
        except socket.timeout:
            pass
def wait_for(text, timeout):
    global buf
    end = time.time() + timeout
    while time.time() < end:
        pump(1)
        if text.encode() in buf:
            buf = b""; return True
    return False
def send(s): ser.sendall(s.encode())

ok = wait_for("login:", 420)
print("login prompt:", ok, flush=True)
screenshot()
report = open(f"{out}/guest-report.txt", "w")
if ok:
    send("muxos\n"); wait_for("Password", 20); send("live\n"); time.sleep(5); pump(3)
    marker = "@@END@@"
    for line in open(cmds_file):
        line = line.strip()
        if not line or line.startswith("#"): continue
        buf = b""
        send(f"echo '### {line}'; {line} 2>&1 | cut -c1-220; echo {marker}\n")
        t0 = time.time()
        while marker.encode() + b"\r\n" not in buf[buf.find(b"### "):] and time.time() - t0 < 60:
            pump(1)
        report.write(buf.decode(errors="replace").replace("\r", "") + "\n"); report.flush()
    screenshot()
    time.sleep(20); screenshot()
report.close()
q.terminate()
print(open(f"{out}/guest-report.txt").read()[:30000])
