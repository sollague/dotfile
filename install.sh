#!/usr/bin/env bash
# install.sh — crea symlinks de dotfiles hacia ~/.config/ y ~
# Uso: bash install.sh

set -euo pipefail

DOTFILES="$( cd "$( dirname "${BASH_SOURCE[0]}" )" && pwd )"
CONFIG="$HOME/.config"

mkdir -p "$CONFIG"

tools=(hypr waybar rofi kitty nvim dunst fastfetch btop)

echo "Instalando dotfiles desde $DOTFILES..."
echo ""

# Asegurar permisos de ejecución en scripts
chmod +x "$DOTFILES"/themes/apply-theme.sh 2>/dev/null || true
chmod +x "$DOTFILES"/hypr/scripts/*.sh "$DOTFILES"/hypr/scripts/*.py "$DOTFILES"/hypr/scripts/volume "$DOTFILES"/hypr/scripts/brightness 2>/dev/null || true
chmod +x "$DOTFILES"/waybar/scripts/*.sh "$DOTFILES"/waybar/scripts/*.py "$DOTFILES"/waybar/scripts/rofi-bluetooth "$DOTFILES"/waybar/scripts/power-menu/powermenu.sh 2>/dev/null || true

# Asegurar que exista un tema generado antes de enlazar
ACTIVE_THEME="midnight-purple"
[ -f "$DOTFILES/themes/current" ] && ACTIVE_THEME="$(tr -d '[:space:]' < "$DOTFILES/themes/current")"
bash "$DOTFILES/themes/apply-theme.sh" "$ACTIVE_THEME" --no-reload

for tool in "${tools[@]}"; do
    target="$CONFIG/$tool"
    source="$DOTFILES/$tool"

    if [ ! -d "$source" ]; then
        echo "Saltando $tool: $source no existe"
        continue
    fi

    if [ -d "$target" ] && [ ! -L "$target" ]; then
        bak="${target}.bak"
        if [ -e "$bak" ]; then
            bak="${target}.bak.$(date +%Y%m%d_%H%M%S)"
        fi
        echo "⚠  Backup: $target → $bak"
        mv "$target" "$bak"
    fi

    ln -sfn "$source" "$target"
    echo "✓  $target → $source"
done

# Enlazar acentos GTK3 / GTK4 generados por themes/apply-theme.sh
if [ -f "$DOTFILES/gtk/gtk.css" ]; then
    for gtkver in gtk-3.0 gtk-4.0; do
        mkdir -p "$CONFIG/$gtkver"
        target_css="$CONFIG/$gtkver/gtk.css"
        if [ -f "$target_css" ] && [ ! -L "$target_css" ]; then
            mv "$target_css" "${target_css}.bak.$(date +%Y%m%d_%H%M%S)"
        fi
        ln -sfn "$DOTFILES/gtk/gtk.css" "$target_css"
        echo "✓  $target_css → $DOTFILES/gtk/gtk.css"
    done
fi

# Enlazar ~/.tmux.conf
if [ -f "$DOTFILES/tmux/tmux.conf" ]; then
    if [ -f "$HOME/.tmux.conf" ] && [ ! -L "$HOME/.tmux.conf" ]; then
        mv "$HOME/.tmux.conf" "$HOME/.tmux.conf.bak.$(date +%Y%m%d_%H%M%S)"
    fi
    ln -sfn "$DOTFILES/tmux/tmux.conf" "$HOME/.tmux.conf"
    echo "✓  $HOME/.tmux.conf → $DOTFILES/tmux/tmux.conf"
fi

echo ""
echo "✅ Listo! Si estás en Hyprland, recarga con: hyprctl reload && pkill -SIGUSR2 waybar"
