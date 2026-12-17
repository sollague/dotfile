#!/usr/bin/env bash
set -euo pipefail

if ! command -v tesseract >/dev/null 2>&1; then
    notify-send -u critical "OCR" "Instala primero con: sudo ~/dotfiles/apply-opt.sh"
    exit 1
fi

AREA="$(slurp)" || exit 0
[ -z "$AREA" ] && exit 0

TEXT="$(grim -g "$AREA" - | tesseract - - -l spa+eng --psm 6 2>/dev/null | sed 's/[[:space:]]*$//')"

if [ -n "$TEXT" ]; then
    printf '%s' "$TEXT" | wl-copy
    notify-send -u low -i edit-copy "OCR copiado" "${TEXT:0:120}"
else
    notify-send -u low -i dialog-warning "OCR" "No se detectó texto en el área"
fi
