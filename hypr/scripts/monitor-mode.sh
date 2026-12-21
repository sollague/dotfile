#!/usr/bin/env bash
set -euo pipefail

STATE_FILE="${XDG_RUNTIME_DIR:-/tmp}/hypr-monitor-mode"
EXTERNAL="HDMI-A-2"
INTERNAL="eDP-1"

# Comprueba si el monitor externo está conectado físicamente
if ! hyprctl monitors all | grep -q "^Monitor ${EXTERNAL} "; then
    hyprctl eval "hl.monitor({ output = '${INTERNAL}', mode = '1366x768@60', position = '0x0', scale = 1 })" >/dev/null
    echo "laptop" > "$STATE_FILE"
    notify-send -u low -i display "Monitores" "Solo pantalla interna (HDMI no detectado)"
    exit 0
fi

CURRENT="$(cat "$STATE_FILE" 2>/dev/null || echo "dual60")"

case "$CURRENT" in
    dual60)
        # Cambiar a solo Samsung a 75.50Hz (máxima fluidez sin tasas mixtas)
        hyprctl eval "hl.monitor({ output = '${EXTERNAL}', mode = '1920x1080@75.50', position = '0x0', scale = 1 }); hl.monitor({ output = '${INTERNAL}', disabled = true })" >/dev/null
        echo "hdmi75" > "$STATE_FILE"
        notify-send -u low -i display "Monitores" "Solo Samsung (1080p @ 75.5Hz)"
        ;;
    hdmi75)
        # Cambiar a solo pantalla interna a 60Hz
        hyprctl eval "hl.monitor({ output = '${INTERNAL}', mode = '1366x768@60', position = '0x0', scale = 1 }); hl.monitor({ output = '${EXTERNAL}', disabled = true })" >/dev/null
        echo "laptop" > "$STATE_FILE"
        notify-send -u low -i display "Monitores" "Solo pantalla de laptop (60Hz)"
        ;;
    *)
        # Volver a ambos monitores sincronizados a 60Hz
        hyprctl eval "hl.monitor({ output = '${INTERNAL}', mode = '1366x768@60', position = '0x0', scale = 1 }); hl.monitor({ output = '${EXTERNAL}', mode = '1920x1080@60', position = '1366x0', scale = 1 })" >/dev/null
        echo "dual60" > "$STATE_FILE"
        notify-send -u low -i display "Monitores" "Ambos monitores (60Hz)"
        ;;
esac
