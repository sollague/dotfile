#!/usr/bin/env bash
# =============================================================================
# zen-mode.sh — Modo Enfoque / Estudio sin distracciones (SUPER + ALT + Z)
# Optimizado para pantalla 1366x768 y ahorro de batería en sesiones largas.
# =============================================================================
set -euo pipefail

STATE_FILE="${XDG_RUNTIME_DIR:-/tmp}/hypr-zen-mode"

if [ ! -f "$STATE_FILE" ]; then
    hyprctl --batch "\
        keyword animations:enabled 0;\
        keyword decoration:shadow:enabled 0;\
        keyword decoration:blur:enabled 0;\
        keyword decoration:rounding 0;\
        keyword decoration:dim_inactive 0;\
        keyword general:gaps_in 0;\
        keyword general:gaps_out 0;\
        keyword general:border_size 1" >/dev/null

    # Ocultar Waybar para aprovechar toda la altura de pantalla
    pkill -SIGUSR1 waybar 2>/dev/null || true
    touch "$STATE_FILE"
    notify-send -u low -i preferences-system "Modo Zen activado" "Sin gaps, blur ni barra. Pulsa SUPER+ALT+Z para volver."
else
    rm -f "$STATE_FILE"
    hyprctl reload >/dev/null
    pkill -SIGUSR1 waybar 2>/dev/null || true
    notify-send -u low -i preferences-system "Modo Zen desactivado" "Configuración visual restaurada."
fi
