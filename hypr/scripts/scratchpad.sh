#!/usr/bin/env bash
# =============================================================================
# scratchpad.sh — Scratchpads dedicados (Special Workspaces) para Hyprland 0.57+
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

spawn_special() {
    local ws="$1"
    local size="$2"
    local cmd="$3"
    hyprctl dispatch "hl.dsp.exec_cmd('${cmd}', { workspace = 'special:${ws} silent', float = true, center = true, size = '${size}' })" >/dev/null
}

toggle_special() {
    hyprctl dispatch "hl.dsp.workspace.toggle_special('$1')" >/dev/null
}

case "$NAME" in
    notes)
        if ! has_window_in_special "notes"; then
            mkdir -p "$HOME/Notas"
            NOTE_FILE="$HOME/Notas/quick-notes.md"
            [ -f "$NOTE_FILE" ] || printf '# Notas rápidas\n\n' > "$NOTE_FILE"
            spawn_special "notes" "72% 76%" "kitty --class scratch-notes nvim ${NOTE_FILE}"
            sleep 0.15
        fi
        toggle_special "notes"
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
            spawn_special "monitor" "80% 78%" "kitty --class scratch-monitor ${MON_CMD}"
            sleep 0.15
        fi
        toggle_special "monitor"
        ;;

    music)
        if ! has_window_in_special "music"; then
            if command -v ncspot >/dev/null 2>&1; then
                spawn_special "music" "76% 74%" "kitty --class scratch-music ncspot"
            elif command -v flatpak >/dev/null 2>&1 && flatpak info io.github.hrkfdn.ncspot >/dev/null 2>&1; then
                spawn_special "music" "76% 74%" "kitty --class scratch-music flatpak run io.github.hrkfdn.ncspot"
            elif command -v flatpak >/dev/null 2>&1 && flatpak info com.spotify.Client >/dev/null 2>&1; then
                spawn_special "music" "82% 80%" "flatpak run com.spotify.Client"
            else
                notify-send -u low "Scratchpad Música" "Instala ncspot o Spotify para usar este scratchpad."
                exit 0
            fi
            sleep 0.2
        fi
        toggle_special "music"
        ;;

    files)
        if ! has_window_in_special "files"; then
            if command -v yazi >/dev/null 2>&1; then
                spawn_special "files" "78% 76%" "kitty --class scratch-files yazi"
            else
                spawn_special "files" "78% 76%" "thunar"
            fi
            sleep 0.15
        fi
        toggle_special "files"
        ;;

    *)
        echo "Uso: $0 <notes|monitor|music|files>" >&2
        exit 1
        ;;
esac
