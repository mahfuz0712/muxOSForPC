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
for p in ("/tmp/qmon.sock", "/tmp/qser.sock", "/tmp/qqmp.sock"):
    if os.path.exists(p): os.unlink(p)
q = subprocess.Popen(["qemu-system-x86_64", "-machine", f"q35,accel={accel}", "-m", os.environ.get("MEM", "8192"), "-smp", "2",
    "-drive", f"if=pflash,format=raw,readonly=on,file={ovmf}",
    *(["-device", "qemu-xhci,id=usbx", "-drive", f"if=none,id=stick,format=raw,readonly=on,file={iso}",
       "-device", "usb-storage,bus=usbx.0,drive=stick,bootindex=1"] if os.environ.get("USB") == "1" else ["-cdrom", iso, "-boot", "d"]),
    "-audiodev", "none,id=snd0", "-device", "intel-hda", "-device", "hda-duplex,audiodev=snd0",
    "-vga", "virtio", "-display", "none", "-device", "qemu-xhci", "-device", "usb-tablet",
    "-qmp", "unix:/tmp/qqmp.sock,server,nowait",
    "-serial", "unix:/tmp/qser.sock,server,nowait", "-monitor", "unix:/tmp/qmon.sock,server,nowait"])
time.sleep(3)

def mon(cmd):
    s = socket.socket(socket.AF_UNIX); s.connect("/tmp/qmon.sock"); s.settimeout(2)
    try: s.recv(4096)
    except Exception: pass
    s.sendall((cmd + "\n").encode()); time.sleep(0.8); s.close()

import json
screen = [1280, 800]
def qmp(execute, **args):
    s = socket.socket(socket.AF_UNIX); s.connect("/tmp/qqmp.sock"); s.settimeout(3)
    f = s.makefile("rw")
    f.readline(); f.write(json.dumps({"execute": "qmp_capabilities"}) + "\n"); f.flush(); f.readline()
    f.write(json.dumps({"execute": execute, "arguments": args}) + "\n"); f.flush()
    try: f.readline()
    except Exception: pass
    s.close()
def click(x, y):
    ax = int(x * 32767 / screen[0]); ay = int(y * 32767 / screen[1])
    qmp("input-send-event", events=[{"type": "abs", "data": {"axis": "x", "value": ax}},
                                     {"type": "abs", "data": {"axis": "y", "value": ay}}])
    time.sleep(0.5)
    qmp("input-send-event", events=[{"type": "btn", "data": {"down": True, "button": "left"}}]); time.sleep(0.15)
    qmp("input-send-event", events=[{"type": "btn", "data": {"down": False, "button": "left"}}]); time.sleep(2)

shot = [0]
def screenshot():
    shot[0] += 1
    ppm = f"{out}/shot-{shot[0]}.ppm"
    mon(f"screendump {ppm}")
    if os.path.exists(ppm):
        with open(ppm, "rb") as fh:
            hdr = fh.readline(); dims = fh.readline().split()
            if hdr.startswith(b"P6") and len(dims) == 2: screen[0], screen[1] = int(dims[0]), int(dims[1])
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
        while buf.count(marker.encode() + b"\r\n") < 2 and time.time() - t0 < 60:
            pump(1)
        report.write(buf.decode(errors="replace").replace("\r", "") + "\n"); report.flush()
    screenshot()
    time.sleep(10)
    # ---- GUI interaction through QEMU's tablet device ----
    print("screen", screen, flush=True)
    click(screen[0] * 0.92, 26); time.sleep(3); screenshot()          # open Quick Settings
    mon("sendkey esc"); time.sleep(2); screenshot()                      # Escape closes it
    click(screen[0] * 0.92, 26); time.sleep(2)                           # open again
    click(screen[0] * 0.30, screen[1] * 0.60); time.sleep(2); screenshot()  # click outside closes
    click(screen[0] * 0.39, screen[1] * 0.95); time.sleep(6); screenshot()   # dock: Files
    # ---- Settings pages, launched from the guest shell into the running compositor ----
    for page in ["network", "bluetooth", "sound", "power", "devices", "software", "account", "display"]:
        buf = b""
        send("pkill mux-settings; R=/run/user/$(id -u); W=$(cd $R && ls -d wayland-[0-9] mux-wayland-0 2>/dev/null | head -1); "
             f"XDG_RUNTIME_DIR=$R WAYLAND_DISPLAY=$W nohup mux-settings --page {page} >/tmp/settings-{page}.log 2>&1 &\n")
        time.sleep(13 if page == 'display' else 9); screenshot()
        send(f"echo '### settings {page}'; cat /tmp/settings-{page}.log | cut -c1-200 | head -8; echo @@END@@\n"); pump(3)
        report.write(buf.decode(errors="replace").replace("\r", "") + "\n"); report.flush()
# ---- window manager: Meta+Up maximizes, Meta+Left / Meta+Right tile (active window = the last Settings page) ----
for k in ["meta_l-up", "meta_l-left", "meta_l-right"]:
    mon("sendkey " + k); time.sleep(4); screenshot()
# ---- Firefox: does it open and can we type in it? ----
send("pkill mux-settings; R=/run/user/$(id -u); XDG_RUNTIME_DIR=$R WAYLAND_DISPLAY=$(cd $R && ls -d wayland-[0-9] mux-wayland-0 2>/dev/null | head -1) MOZ_ENABLE_WAYLAND=1 nohup firefox-esr --new-window about:blank >/tmp/ff.log 2>&1 &\n"); pump(2)
time.sleep(45); screenshot()
for k in ["ctrl-l", "h", "e", "l", "l", "o", "1", "2", "3"]:
    mon("sendkey " + k); time.sleep(0.4)
time.sleep(3); screenshot()
buf = b""
send("echo '### firefox'; tail -5 /tmp/ff.log | cut -c1-200; grep -a -m3 'GL_RENDERER\\|renderer' /home/muxos/.local/state/mux/session.log | cut -c1-200; echo @@END@@\n"); pump(3)
report.write(buf.decode(errors="replace").replace("\r", "") + "\n")
# ---- session report: default session is Wayfire + mux-shell ----
buf = b""
send("echo '### session'; ls /run/user/$(id -u) | head; pgrep -a 'wayfire|mux-shell|muxwm' | cut -c1-120; echo @@END@@\n"); pump(5)
report.write(buf.decode(errors="replace").replace("\r", "") + "\n"); report.flush()
# ---- developer workflow: apt (gcc, g++, cmake, ninja), wget, VS Code .deb, lock screen ----
def run(title, cmd, timeout=300):
    global buf
    buf = b""
    send(f"echo '### {title}'; {cmd} 2>&1 | cut -c1-200; echo @@END@@\n")
    t0 = time.time()
    while buf.count(b"@@END@@\r\n") < 2 and time.time() - t0 < timeout:
        pump(2)
    report.write(buf.decode(errors="replace").replace("\r", "") + "\n"); report.flush()

run("sudo", "sudo -n true; echo rc=$?", 30)
run("apt update", "sudo -n apt-get update | tail -3", 240)
run("apt install toolchain", "sudo -n env DEBIAN_FRONTEND=noninteractive apt-get install -y gcc g++ cmake ninja-build wget | tail -4", 900)
run("toolchain versions", "gcc --version | head -1; g++ --version | head -1; cmake --version | head -1; ninja --version; wget --version | head -1", 60)
run("compile hello", "printf '#include <iostream>\\nint main(){std::cout<<\"hello from g++\"<<std::endl;}\\n' > /tmp/h.cpp && g++ /tmp/h.cpp -o /tmp/h && /tmp/h", 90)
run("download vscode", "wget -q -O /tmp/code.deb 'https://code.visualstudio.com/sha/download?build=stable&os=linux-deb-x64'; ls -la /tmp/code.deb; file /tmp/code.deb | cut -c1-100", 600)
run("install vscode", "sudo -n env DEBIAN_FRONTEND=noninteractive apt-get install -y /tmp/code.deb | tail -4; which code; dpkg -l code | tail -1", 900)
send("R=/run/user/$(id -u); W=$(cd $R && ls -d wayland-[0-9] | head -1); XDG_RUNTIME_DIR=$R WAYLAND_DISPLAY=$W nohup code </dev/null --user-data-dir=/tmp/vsc --ozone-platform=wayland /tmp/h.cpp >/tmp/code.log 2>&1 &\n"); pump(2)
time.sleep(60); screenshot(); time.sleep(10); screenshot()
run("vscode process", "pgrep -a code | head -2 | cut -c1-120; tail -5 /tmp/code.log", 30)
# Quick Settings (Wi-Fi list) and lock screen
click(screen[0] * 0.92, 26); time.sleep(8); screenshot()
mon("sendkey esc"); time.sleep(2)
run("shell log", "grep -a -i 'qml\\|error\\|warn\\|WAYFIRE' /home/muxos/.local/state/mux/session.log | grep -av IconProvider | grep -av Failed.to.get.image | tail -25", 30)

def typ(text):
    names = {" ": "spc", "/": "slash", ".": "dot", "-": "minus", "\n": "ret", ";": "semicolon", ">": "shift-dot", "&": "shift-7", "$": "shift-4", "|": "shift-backslash", "?": "shift-slash", "_": "shift-minus", "=": "equal"}
    for c in text:
        mon("sendkey " + names.get(c, c)); time.sleep(0.2)

# audio
run("audio", "aplay -l | head -8; wpctl status | sed -n 1,25p; timeout 6 speaker-test -t sine -l 1 -c 2 >/tmp/st.log 2>&1; echo speaker-test rc=$?; tail -3 /tmp/st.log", 60)
# numpad in an X11 terminal (NumLock off by default on many laptops)
send("R=/run/user/$(id -u); W=$(cd $R && ls -d wayland-[0-9] | head -1); rm -f /tmp/np.txt; XDG_RUNTIME_DIR=$R WAYLAND_DISPLAY=$W DISPLAY=:0 nohup xterm -geometry 40x6+300+200 -e sh -c 'cat > /tmp/np.txt' </dev/null >/dev/null 2>&1 &\n"); pump(2)
time.sleep(8)
for k in ["kp_1", "kp_2", "kp_3", "kp_enter", "ctrl-d"]:
    mon("sendkey " + k); time.sleep(0.5)
time.sleep(2); screenshot()
run("numpad", "od -c /tmp/np.txt | head -3", 20)
# Mouse & Touchpad settings -> wayfire.ini (live reload)
run("input conf", "printf '[input]\\nnaturalScroll=true\\ntapToClick=true\\npointerSpeed=0.3\\n' >> ~/.config/mux/mux.conf; mux-wayfire-conf; sleep 3; grep -n 'natural_scroll\\|tap_to_click\\|cursor_speed\\|numlock\\|xkb_' ~/.config/mux/wayfire.ini; grep -a -i 'reload' /home/muxos/.local/state/mux/session.log | tail -3", 30)
# desktop context menu (right click on the wallpaper) and Meta+Space launcher
run("mem loaded (firefox + vscode + files open)", "echo MemTotal; free -m; echo; zramctl; swapon --show; echo; echo pressure; cat /proc/pressure/memory; echo; echo top-rss; ps -eo rss,comm --sort=-rss | head -14; echo; grep -a 'renderer' /home/muxos/.local/state/mux/session.log | tail -2; cat /proc/sys/vm/swappiness /proc/sys/vm/page-cluster; systemctl is-active earlyoom zramswap; cat /etc/default/earlyoom | grep -c ARGS", 40)
run("close apps", "pkill -f /usr/share/code; pkill firefox; pkill xterm; sleep 2; echo closed", 30)
mon("sendkey esc"); time.sleep(1)
run("mem idle desktop (apps closed)", "echo MemTotal; free -m; echo; zramctl; swapon --show; echo; echo pressure; cat /proc/pressure/memory; echo; echo top-rss; ps -eo rss,comm --sort=-rss | head -14; echo; grep -a 'renderer' /home/muxos/.local/state/mux/session.log | tail -2; cat /proc/sys/vm/swappiness /proc/sys/vm/page-cluster; systemctl is-active earlyoom zramswap; cat /etc/default/earlyoom | grep -c ARGS", 40)
click(screen[0] * 0.55, screen[1] * 0.45)
mon("sendkey meta_l-spc"); time.sleep(5); screenshot(); mon("sendkey esc"); time.sleep(2)
mon("sendkey esc"); time.sleep(1)
# MUX terminal: run the compiled program
send("R=/run/user/$(id -u); W=$(cd $R && ls -d wayland-[0-9] | head -1); XDG_RUNTIME_DIR=$R WAYLAND_DISPLAY=$W nohup mux-terminal </dev/null >/tmp/term.log 2>&1 &\n"); pump(2)
time.sleep(15)
typ("    /tmp/h\n"); time.sleep(3)
typ("sudo apt-get install -y wget >/dev/null 2>&1; echo apt-ok $?\n"); time.sleep(8); screenshot()
# Wi-Fi: virtual radios (mac80211_hwsim) + hostapd, then the Quick Settings Wi-Fi list
run("wifi setup", "sudo -n modprobe mac80211_hwsim radios=2; sudo -n env DEBIAN_FRONTEND=noninteractive apt-get install -y hostapd iw | tail -2; sudo -n nmcli radio wifi on; sleep 3; nmcli -t device | head; iw dev | grep Interface", 400)
run("wifi ap", "sudo -n nmcli device set wlan1 managed no; printf 'interface=wlan1\\ndriver=nl80211\\nssid=MUX-Test\\nhw_mode=g\\nchannel=1\\nwpa=2\\nwpa_passphrase=muxtest123\\nwpa_key_mgmt=WPA-PSK\\nrsn_pairwise=CCMP\\n' > /tmp/hostapd.conf; sudo -n hostapd -B /tmp/hostapd.conf | tail -3; sleep 3; sudo -n nmcli device wifi rescan; sleep 8; nmcli -t -f SSID,SIGNAL device wifi list; sudo -n iw dev wlan0 scan | grep -i ssid | head -3", 90)
time.sleep(6)
click(screen[0] * 0.92, 26); time.sleep(10); screenshot()
# Quick Settings interaction (input-region fix): expand Wi-Fi list, then Esc, then click-outside
click(screen[0] * 0.74, screen[1] * 0.478); time.sleep(10); screenshot()      # Wi-Fi networks row -> list
mon("sendkey esc"); time.sleep(3); screenshot()                                # Esc must close the panel
click(screen[0] * 0.92, 26); time.sleep(4)
click(screen[0] * 0.30, screen[1] * 0.60); time.sleep(3); screenshot()        # click outside must close it
# ---- lock screen (swaylock + Wayfire session-lock): password check, Super+L, wrong then right password, idle lock ----
run("pwcheck", "echo live | /sbin/unix_chkpwd muxos nullok; echo unix_chkpwd-rc=$?; echo wrong | /sbin/unix_chkpwd muxos nullok; echo wrong-rc=$?", 20)
mon("sendkey meta_l-l"); time.sleep(6); screenshot()
run("lock procs", "pgrep -a swaylock | cut -c1-80", 20)
typ("wrongpw\n"); time.sleep(4); screenshot()
typ("live\n"); time.sleep(5); screenshot()
run("after unlock", "pgrep -a swaylock | cut -c1-80; echo swaylock-check-done", 20)
run("idle", "pkill swayidle; R=/run/user/$(id -u); W=$(cd $R && ls -d wayland-[0-9] | head -1); XDG_RUNTIME_DIR=$R WAYLAND_DISPLAY=$W MUX_IDLE_SECONDS=20 nohup mux-idle </dev/null >/tmp/idle.log 2>&1 & sleep 2; pgrep -a swayidle | cut -c1-120; cat /tmp/idle.log", 30)
time.sleep(35); screenshot()
typ("live\n"); time.sleep(5); screenshot()
run("after idle unlock", "pgrep -a swaylock | cut -c1-80; echo idle-check-done", 20)
buf = b""
send("echo '### WM log'; grep -a 'WM:' /home/muxos/.local/state/mux/session.log | tail -20 | cut -c1-220; echo @@END@@\n"); pump(4)
report.write(buf.decode(errors="replace").replace("\r", "") + "\n")
report.close()
q.terminate()
print(open(f"{out}/guest-report.txt").read()[:30000])
