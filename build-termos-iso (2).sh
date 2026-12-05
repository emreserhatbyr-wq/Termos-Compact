#!/bin/bash
# termOS Compact Edition - ISO derleme betiği (v4: giris yok, dogrudan systemd servisi)
set -e
[ -f termos.html ] || { echo "termos.html bu klasörde olmalı"; exit 1; }
command -v lb >/dev/null || { apt-get update && apt-get install -y live-build debootstrap debian-archive-keyring; }
rm -rf build && mkdir build && cd build

M=http://deb.debian.org/debian/
lb config --mode debian --distribution bookworm --architectures amd64 \
  --parent-distribution bookworm --mirror-bootstrap $M --mirror-chroot $M --mirror-binary $M \
  --parent-mirror-bootstrap $M --parent-mirror-chroot $M --parent-mirror-binary $M \
  --apt-recommends false \
  --binary-images iso-hybrid --debian-installer none \
  --archive-areas "main contrib non-free non-free-firmware" \
  --iso-application "termOS Compact Edition" --iso-volume "TERMOS_CE" \
  --bootappend-live "boot=live components nomodeset hostname=termos username=user"

mkdir -p config/package-lists
cat > config/package-lists/termos.list.chroot <<EOP
xserver-xorg-core xserver-xorg-input-all xserver-xorg-video-fbdev xserver-xorg-video-vesa xserver-xorg-video-vmware
xinit x11-xserver-utils dbus-x11 libgl1-mesa-dri
chromium network-manager network-manager-gnome fonts-dejavu firmware-linux-free
EOP

# termOS arayüzü
mkdir -p config/includes.chroot/opt/termos
cp ../termos.html config/includes.chroot/opt/termos/index.html

# Oturum betiği (giriş/PAM kullanmadan, root olarak X + Chromium)
cat > config/includes.chroot/opt/termos/session.sh <<'EOP'
#!/bin/sh
xsetroot -solid '#0b3c7a'
nm-applet &
exec dbus-launch --exit-with-session chromium --kiosk --no-sandbox --disable-gpu \
  --disable-dev-shm-usage --no-first-run --disable-infobars \
  --user-data-dir=/tmp/termos file:///opt/termos/index.html
EOP
chmod +x config/includes.chroot/opt/termos/session.sh

# Açılışta doğrudan başlayan servis
U=config/includes.chroot/etc/systemd/system
mkdir -p $U/multi-user.target.wants
cat > $U/termos.service <<'EOP'
[Unit]
Description=termOS Compact Edition arayuzu
After=systemd-user-sessions.service network.target
Conflicts=getty@tty1.service
After=getty@tty1.service

[Service]
Environment=HOME=/root
ExecStart=/usr/bin/xinit /opt/termos/session.sh -- :0 vt1 -nolisten tcp
Restart=always
RestartSec=3
StandardInput=tty
TTYPath=/dev/tty1
TTYReset=yes
TTYVHangup=yes

[Install]
WantedBy=multi-user.target
EOP
ln -sf ../termos.service $U/multi-user.target.wants/termos.service

# Hata ayıklama için root parolası: live
mkdir -p config/hooks/live
cat > config/hooks/live/0100-rootpw.hook.chroot <<'EOP'
#!/bin/sh
echo "root:live" | chpasswd
EOP
chmod +x config/hooks/live/0100-rootpw.hook.chroot

lb build
mv live-image-amd64.hybrid.iso ../termOS-Compact-Edition.iso
echo "Hazır: termOS-Compact-Edition.iso"
