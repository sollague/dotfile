#!/usr/bin/env bash
set -e

DOTFILES="$HOME/dotfiles"
FONT_DIR="$HOME/.local/share/fonts/JetBrainsMonoNerd"

echo "=== 1. Instalando JetBrainsMono Nerd Font ==="
mkdir -p "$FONT_DIR"
if [ ! -f "$FONT_DIR/JetBrainsMonoNerdFont-Regular.ttf" ]; then
    echo "Descargando JetBrainsMono Nerd Font..."
    curl -fsSL -o /tmp/JetBrainsMono.tar.xz https://github.com/ryanoasis/nerd-fonts/releases/latest/download/JetBrainsMono.tar.xz
    tar -xf /tmp/JetBrainsMono.tar.xz -C "$FONT_DIR"
    rm -f /tmp/JetBrainsMono.tar.xz
    echo "Fuente descargada y descomprimida correctamente."
else
    echo "JetBrainsMono Nerd Font ya está instalada."
fi

echo "Actualizando caché de fuentes..."
fc-cache -f "$HOME/.local/share/fonts"

echo "=== 2. Creando enlaces simbólicos en ~/.config ==="
bash "$DOTFILES/install.sh"

echo "=== 3. Recargando Waybar y Hyprland ==="
if pgrep -x waybar >/dev/null 2>&1; then
    echo "Reiniciando waybar..."
    killall waybar 2>/dev/null || true
    sleep 0.5
    nohup waybar >/dev/null 2>&1 &
fi

if command -v hyprctl >/dev/null 2>&1; then
    echo "Recargando Hyprland..."
    hyprctl reload 2>/dev/null || true
fi

echo "=== Configuración completada con éxito ==="
