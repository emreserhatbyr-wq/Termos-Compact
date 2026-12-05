#!/bin/bash
# termOS Compact Edition - ISO derleme betiği
# Gereksinim: Debian/Ubuntu bir bilgisayar, root yetkisi, internet.
# Kullanım: termos.html ile aynı klasörde:  sudo bash build-termos-iso.sh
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
  --bootappend-live "boot=live components hostname=termos username=user"

mkdir -p config/package-lists
cat > config/package-lists/termos.list.chroot <<EOP
xserver-xorg-core xserver-xorg-legacy xserver-xorg-input-all xserver-xorg-video-all xserver-xorg-video-vmware
xinit x11-xserver-utils dbus-x11 dbus-user-session libpam-systemd libgl1-mesa-dri
chromium network-manager network-manager-gnome fonts-dejavu firmware-linux-free
EOP

# termOS arayüzü
mkdir -p config/includes.chroot/opt/termos
cp ../termos.html config/includes.chroot/opt/termos/index.html

# Xorg normal kullanıcıyla başlayabilsin
mkdir -p config/includes.chroot/etc/X11
printf "allowed_users=anybody\nneeds_root_rights=yes\n" > config/includes.chroot/etc/X11/Xwrapper.config

# Otomatik giriş (tty1)
D=config/includes.chroot/etc/systemd/system/getty@tty1.service.d
mkdir -p $D
cat > $D/autologin.conf <<EOP
[Service]
ExecStart=
ExecStart=-/sbin/agetty --autologin user --noclear %I \$TERM
EOP

# Girişten sonra X + tam ekran termOS
S=config/includes.chroot/etc/skel
mkdir -p $S
cat > $S/.bash_profile <<'EOP'
[ -z "$DISPLAY" ] && [ "$(tty)" = /dev/tty1 ] && startx
EOP
cat > $S/.xinitrc <<'EOP'
xsetroot -solid '#0b3c7a'
nm-applet &
exec chromium --kiosk --no-sandbox --disable-gpu --disable-dev-shm-usage --no-first-run --disable-infobars \
  --user-data-dir=/tmp/termos file:///opt/termos/index.html
EOP

lb build
mv live-image-amd64.hybrid.iso ../termOS-Compact-Edition.iso
echo "Hazır: termOS-Compact-Edition.iso (Rufus/balenaEtcher ile USB'ye yazın veya VirtualBox'ta açın)"
