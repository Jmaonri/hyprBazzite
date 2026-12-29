#!/bin/bash

set -ouex pipefail

# Copy the contents of system_files/ of the git repo to /
cp -avf "/ctx/system_files"/. /

### Install packages

# Packages can be installed from any enabled yum repo on the image.
# RPMfusion repos are available by default in ublue main images
# List of rpmfusion packages can be found here:
# https://mirrors.rpmfusion.org/mirrorlist?path=free/fedora/updates/43/x86_64/repoview/index.html&protocol=https&redirect=1

# Hyprland from the COPR requires Fedora's Xwayland, which conflicts with Bazzite's Terra build
dnf5 -y swap terra-xorg-x11-server-Xwayland xorg-x11-server-Xwayland

dnf5 -y copr enable sdegler/hyprland

# this installs a package from fedora repos
dnf5 install -y xorg-x11-server-Xwayland \
    hyprland hyprland-guiutils \
    hyprlock hypridle hyprpaper hyprpolkitagent \
    xdg-desktop-portal-hyprland \
    waybar wofi mako kitty \
    grim slurp wl-clipboard brightnessctl pavucontrol \
    adw-gtk3-theme \
    qt6ct qt5ct kvantum \
    papirus-icon-theme \
    nwg-look \
    greetd tuigreet \
    gnome-keyring gnome-keyring-pam \
    zsh zsh-autosuggestions zsh-syntax-highlighting \
    nodejs nodejs-npm \
    nodejs22-full-i18n 

dnf5 -y copr disable sdegler/hyprland

### Helium browser (official COPR: https://github.com/imputnet/helium-linux)
# The RPM installs into /opt, which on atomic images is a symlink to /var/opt.
# /var is only populated on first deploy and never updated afterwards, so move
# Helium into /usr (which updates with the image) and link it back at boot.
mkdir -p /var/opt
dnf5 -y copr enable imput/helium
dnf5 -y install helium-bin
dnf5 -y copr disable imput/helium
mv /var/opt/helium /usr/lib/helium
echo 'L+ /var/opt/helium - - - - /usr/lib/helium' > /usr/lib/tmpfiles.d/helium.conf

dnf5 -y install --enable-repo=terra discord

# Make Helium the system-wide default browser (/etc/xdg overrides Bazzite's
# Firefox defaults in /usr/share/applications/mimeapps.list)
cat >> /etc/xdg/mimeapps.list <<'EOF'
text/html=helium.desktop
application/xhtml+xml=helium.desktop
x-scheme-handler/http=helium.desktop
x-scheme-handler/https=helium.desktop
EOF

cat > /etc/greetd/config.toml <<'EOF'
[terminal]
vt = 1

[default_session]
command = "tuigreet --time --remember --remember-session --asterisks --cmd start-hyprland"
user = "greetd"
EOF

# Default login shell for newly created users (existing users: usermod -s /usr/bin/zsh <user>)
sed -i 's|^SHELL=.*|SHELL=/usr/bin/zsh|' /etc/default/useradd
grep -qx 'SHELL=/usr/bin/zsh' /etc/default/useradd

mkdir -p /etc/dconf/db/local.d
cat > /etc/dconf/db/local.d/00-theme <<'EOF'
[org/gnome/desktop/interface]
gtk-theme='adw-gtk3-dark'
icon-theme='Papirus-Dark'
cursor-theme='breeze_cursors'
color-scheme='prefer-dark'
EOF
dconf update

# Cache directory must be created for --remember* features to work. 
# The directory must be owned by the user running the greeter.
# https://github.com/tuigreet/tuigreet
echo 'd /var/cache/tuigreet 0755 greetd greetd -' > /usr/lib/tmpfiles.d/tuigreet.conf

systemctl disable plasmalogin.service fedora-kinoite-plasmalogin-workaround.service
systemctl enable greetd.service

# Use a COPR Example:
#
# dnf5 -y copr enable ublue-os/staging
# dnf5 -y install package
# Disable COPRs so they don't end up enabled on the final image:
# dnf5 -y copr disable ublue-os/staging

# Total KDE death
dnf5 -y remove plasma-workspace plasma-desktop kwin firefox

# Bazzite's Firefox is a system Flatpak in /var, which the image build can't touch,
# so remove it at boot. Runs once per machine (stamp file), so a later manual
# reinstall of Firefox is left alone.
cat > /usr/lib/systemd/system/remove-firefox-flatpak.service <<'EOF'
[Unit]
Description=Remove the preinstalled Firefox Flatpak (once)
After=local-fs.target bazzite-flatpak-manager.service
ConditionPathExists=!/var/lib/hyprbazzite/firefox-flatpak-removed

[Service]
Type=oneshot
StateDirectory=hyprbazzite
ExecStart=/usr/bin/bash -c 'if flatpak info --system org.mozilla.firefox >/dev/null 2>&1; then flatpak uninstall --system --noninteractive --assumeyes org.mozilla.firefox; fi'
ExecStartPost=/usr/bin/touch /var/lib/hyprbazzite/firefox-flatpak-removed

[Install]
WantedBy=multi-user.target
EOF
systemctl enable remove-firefox-flatpak.service

# Bazzite's Discourse forum shortcut (loose files, not owned by any RPM)
rm -f /usr/share/applications/discourse.desktop /usr/share/ublue-os/bazzite/discourse.svg

#### Example for enabling a System Unit File

systemctl enable podman.socket
