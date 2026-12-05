#!/bin/bash
# termOS Compact Edition - ISO derleme betiği (v3: lightdm + openbox)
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
lightdm lightdm-gtk-greeter openbox libpam-systemd dbus-x11 dbus-user-session x11-xserver-utils libgl1-mesa-dri
chromium network-manager network-manager-gnome fonts-dejavu firmware-linux-free
EOP

# termOS arayüzü
mkdir -p config/includes.chroot/opt/termos
cp ../termos.html config/includes.chroot/opt/termos/index.html

# Otomatik giriş: lightdm -> openbox
mkdir -p config/includes.chroot/etc/lightdm/lightdm.conf.d
cat > config/includes.chroot/etc/lightdm/lightdm.conf.d/50-termos.conf <<EOP
[Seat:*]
autologin-user=user
autologin-user-timeout=0
autologin-session=openbox
user-session=openbox
EOP

# Oturum açılınca tam ekran termOS
S=config/includes.chroot/etc/skel/.config/openbox
mkdir -p $S
cat > $S/autostart <<'EOP'
xsetroot -solid '#0b3c7a' &
nm-applet &
chromium --kiosk --no-sandbox --disable-gpu --disable-dev-shm-usage --no-first-run --disable-infobars \
  --user-data-dir=/tmp/termos file:///opt/termos/index.html &
EOP

lb build
mv live-image-amd64.hybrid.iso ../termOS-Compact-Edition.iso
echo "Hazır: termOS-Compact-Edition.iso"
