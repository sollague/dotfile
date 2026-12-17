#!/usr/bin/env bash
# =============================================================================
# scratchpad.sh — Scratchpads dedicados (Special Workspaces) para Hyprland
# Uso: scratchpad.sh <notes|monitor|music|files>
# =============================================================================
set -euo pipefail

NAME="${1:-}"
[ -n "$NAME" ] || exit 1

has_window_in_special() {
    local ws="special:$1"
    hyprctl clients -j 2>/dev/null | python3 -c '
import json, sys
ws = sys.argv[1]
clients = json.load(sys.stdin)
sys.exit(0 if any(c.get("workspace", {}).get("name") == ws for c in clients) else 1)
' "$ws"
}

case "$NAME" in
    notes)
        if ! has_window_in_special "notes"; then
            mkdir -p "$HOME/Notas"
            NOTE_FILE="$HOME/Notas/quick-notes.md"
            [ -f "$NOTE_FILE" ] || printf '# Notas rápidas\n\n' > "$NOTE_FILE"
            hyprctl dispatch exec "[workspace special:notes silent; float; center; size 72% 76%] kitty --class scratch-notes -e nvim $NOTE_FILE"
            sleep 0.15
        fi
        hyprctl dispatch togglespecialworkspace notes
        ;;

    monitor)
        if ! has_window_in_special "monitor"; then
            if command -v btop >/dev/null 2>&1; then
                MON_CMD="btop"
            elif command -v htop >/dev/null 2>&1; then
                MON_CMD="htop"
            else
                MON_CMD="top"
            fi
            hyprctl dispatch exec "[workspace special:monitor silent; float; center; size 80% 78%] kitty --class scratch-monitor -e $MON_CMD"
            sleep 0.15
        fi
        hyprctl dispatch togglespecialworkspace monitor
        ;;

    music)
        if ! has_window_in_special "music"; then
            if command -v ncspot >/dev/null 2>&1; then
                hyprctl dispatch exec "[workspace special:music silent; float; center; size 76% 74%] kitty --class scratch-music -e ncspot"
            elif command -v flatpak >/dev/null 2>&1 && flatpak info io.github.hrkfdn.ncspot >/dev/null 2>&1; then
                hyprctl dispatch exec "[workspace special:music silent; float; center; size 76% 74%] kitty --class scratch-music -e flatpak run io.github.hrkfdn.ncspot"
            elif command -v flatpak >/dev/null 2>&1 && flatpak info com.spotify.Client >/dev/null 2>&1; then
                hyprctl dispatch exec "[workspace special:music silent; float; center; size 82% 80%] flatpak run com.spotify.Client"
            else
                notify-send -u low "Scratchpad Música" "Instala ncspot o Spotify para usar este scratchpad."
                exit 0
            fi
            sleep 0.2
        fi
        hyprctl dispatch togglespecialworkspace music
        ;;

    files)
        if ! has_window_in_special "files"; then
            if command -v yazi >/dev/null 2>&1; then
                hyprctl dispatch exec "[workspace special:files silent; float; center; size 78% 76%] kitty --class scratch-files -e yazi"
            else
                hyprctl dispatch exec "[workspace special:files silent; float; center; size 78% 76%] thunar"
            fi
            sleep 0.15
        fi
        hyprctl dispatch togglespecialworkspace files
        ;;

    *)
        echo "Uso: $0 <notes|monitor|music|files>" >&2
        exit 1
        ;;
esac
