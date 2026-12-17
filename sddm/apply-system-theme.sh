#!/usr/bin/env bash
set -euo pipefail

if [ "$EUID" -ne 0 ]; then
    echo "Ejecuta este script con sudo: sudo $0"
    exit 1
fi

TARGET_USER="${SUDO_USER:-sollague}"
TARGET_HOME="$(getent passwd "$TARGET_USER" | cut -d: -f6)"
DOTFILES="$TARGET_HOME/dotfiles"

echo "=== 1. Instalando papirus-icon-theme, adw-gtk3-theme y earlyoom ==="
dnf install -y papirus-icon-theme adw-gtk3-theme earlyoom
systemctl enable --now earlyoom

echo "=== 2. Instalando cursor Bibata-Modern-Classic a nivel de sistema ==="
rm -rf /usr/share/icons/Bibata-Modern-Classic
cp -r --no-preserve=context "$TARGET_HOME/.local/share/icons/Bibata-Modern-Classic" /usr/share/icons/Bibata-Modern-Classic
chmod -R a+rX /usr/share/icons/Bibata-Modern-Classic

echo "=== 3. Instalando tema SDDM midnight-purple ==="
rm -rf /usr/share/sddm/themes/midnight-purple
cp -r --no-preserve=context "$DOTFILES/sddm/midnight-purple" /usr/share/sddm/themes/midnight-purple
chmod -R a+rX /usr/share/sddm/themes/midnight-purple

echo "=== 4. Configurando /etc/sddm.conf.d/theme.conf ==="
mkdir -p /etc/sddm.conf.d
cat > /etc/sddm.conf.d/theme.conf <<'EOF'
[Theme]
Current=midnight-purple
CursorTheme=Bibata-Modern-Classic
CursorSize=24
EOF
chmod 0644 /etc/sddm.conf.d/theme.conf

echo "=== 5. Restaurando contextos SELinux (Fedora) ==="
if command -v restorecon >/dev/null 2>&1; then
    restorecon -RF /usr/share/sddm/themes/midnight-purple /usr/share/icons/Bibata-Modern-Classic /etc/sddm.conf.d/theme.conf
fi

echo "=== 6. Activando adw-gtk3-dark y Papirus-Dark en GTK3/GTK4 ==="
for cfg in "$TARGET_HOME/.config/gtk-3.0/settings.ini" "$TARGET_HOME/.config/gtk-4.0/settings.ini"; do
    if [ -f "$cfg" ]; then
        sed -i 's/^gtk-theme-name=.*/gtk-theme-name=adw-gtk3-dark/' "$cfg"
        sed -i 's/^gtk-icon-theme-name=.*/gtk-icon-theme-name=Papirus-Dark/' "$cfg"
    fi
done

TARGET_UID="$(id -u "$TARGET_USER")"
sudo -u "$TARGET_USER" DBUS_SESSION_BUS_ADDRESS="unix:path=/run/user/$TARGET_UID/bus" \
    gsettings set org.gnome.desktop.interface gtk-theme 'adw-gtk3-dark' || true
sudo -u "$TARGET_USER" DBUS_SESSION_BUS_ADDRESS="unix:path=/run/user/$TARGET_UID/bus" \
    gsettings set org.gnome.desktop.interface icon-theme 'Papirus-Dark' || true

echo "=== Listo: SDDM midnight-purple, Papirus-Dark, adw-gtk3-dark y Bibata aplicados ==="
