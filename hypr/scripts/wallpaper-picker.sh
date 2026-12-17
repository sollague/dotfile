#!/usr/bin/env bash
set -euo pipefail

WALL_DIRS=("$HOME/Wallpapers")
mapfile -t FILES < <(find "${WALL_DIRS[@]}" -maxdepth 2 -type f \( -iname '*.png' -o -iname '*.jpg' -o -iname '*.jpeg' -o -iname '*.webp' \) 2>/dev/null | sort)

if [ "${#FILES[@]}" -eq 0 ]; then
    notify-send -u low "Wallpapers" "No se encontraron imágenes en ~/Wallpapers"
    exit 0
fi

SHUFFLE_LABEL="󰒟 Mezclar todos los workspaces (aleatorio)"
MENU_ITEMS="$(printf '%s\n' "$SHUFFLE_LABEL"; printf '%s\n' "${FILES[@]}" | sed "s|$HOME/||")"
CHOSEN="$(printf '%s\n' "$MENU_ITEMS" | rofi -dmenu -i -p "Wallpaper")" || exit 0
[ -z "$CHOSEN" ] && exit 0

CTRL_SOCK="${XDG_RUNTIME_DIR:-/run/user/$(id -u)}/hypr-desktop.sock"

send_ctrl() {
    python3 -c '
import socket, sys
s = socket.socket(socket.AF_UNIX, socket.SOCK_STREAM)
s.settimeout(2.0)
s.connect(sys.argv[1])
s.sendall(sys.argv[2].encode("utf-8"))
s.close()
' "$CTRL_SOCK" "$1"
}

if [ "$CHOSEN" = "$SHUFFLE_LABEL" ]; then
    if [ -S "$CTRL_SOCK" ]; then
        send_ctrl "shuffle"
    else
        pkill -USR1 -f hypr-desktop.py 2>/dev/null || true
    fi
    notify-send -u low -i preferences-desktop-wallpaper "Wallpapers" "Baraja mezclada aleatoriamente"
    exit 0
fi

FULL_PATH="$HOME/$CHOSEN"
[ -f "$FULL_PATH" ] || exit 1

if [ -S "$CTRL_SOCK" ]; then
    send_ctrl "set $FULL_PATH"
else
    pkill -x swaybg 2>/dev/null || true
    nohup swaybg -i "$FULL_PATH" -m fill >/dev/null 2>&1 &
fi

# Sincroniza también el fondo en hyprlock.conf
LOCK_CONF="$HOME/dotfiles/hypr/hyprlock.conf"
if [ -f "$LOCK_CONF" ]; then
    sed -i "s|^[[:space:]]*path = .*|    path = $FULL_PATH|" "$LOCK_CONF"
fi

notify-send -u low -i preferences-desktop-wallpaper "Wallpaper actualizado" "$(basename "$FULL_PATH")"
