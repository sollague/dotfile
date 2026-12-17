#!/usr/bin/env bash
set -euo pipefail

if ! command -v zbarimg >/dev/null 2>&1; then
    notify-send -u critical "Lector QR" "Instala primero con: sudo ~/dotfiles/apply-opt.sh"
    exit 1
fi

AREA="$(slurp)" || exit 0
[ -z "$AREA" ] && exit 0

RESULT="$(grim -g "$AREA" - | zbarimg --quiet --raw - 2>/dev/null | head -n 1 || true)"

if [ -n "$RESULT" ]; then
    printf '%s' "$RESULT" | wl-copy
    notify-send -u low -i edit-copy "QR copiado" "${RESULT:0:120}"
else
    notify-send -u low -i dialog-warning "Lector QR" "No se detectó ningún código QR"
fi
