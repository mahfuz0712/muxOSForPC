# One command per line; run inside the live system over the serial console (user muxos).
systemctl is-enabled greetd
systemctl status greetd --no-pager -l | head -25
journalctl -b -u greetd --no-pager | tail -40
cat /etc/greetd/config.toml
ls -l /usr/bin/muxwm /usr/bin/mux-greeter /usr/bin/mux-session /usr/bin/cage /usr/bin/mux-settings
dpkg -l | grep -E "mux|greetd|cage|plymouth" | cut -c1-100
loginctl list-sessions --no-pager
ls -l /dev/dri /dev/input | head -20
id
journalctl -b -p err --no-pager | tail -30
