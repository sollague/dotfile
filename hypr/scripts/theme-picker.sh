#!/usr/bin/env bash
# =============================================================================
# theme-picker.sh — Selector visual de paletas en Rofi (SUPER + ALT + T)
# =============================================================================
set -euo pipefail

DOTFILES="$HOME/dotfiles"
PALETTES_DIR="$DOTFILES/themes/palettes"
CURRENT_FILE="$DOTFILES/themes/current"
CURRENT_THEME=""
[ -f "$CURRENT_FILE" ] && CURRENT_THEME="$(tr -d '[:space:]' < "$CURRENT_FILE")"

declare -a LABELS=()
declare -A ID_MAP=()

for file in "$PALETTES_DIR"/*.env; do
    [ -f "$file" ] || continue
    id="$(basename "$file" .env)"
    # Leer nombre y descripción sin ejecutar código arbitrario
    name="$(grep -m1 '^THEME_NAME=' "$file" | cut -d'"' -f2)"
    desc="$(grep -m1 '^THEME_DESC=' "$file" | cut -d'"' -f2)"
    [ -z "$name" ] && name="$id"

    if [ "$id" = "$CURRENT_THEME" ]; then
        label="  $name  —  $desc"
    else
        label="  $name  —  $desc"
    fi
    LABELS+=("$label")
    ID_MAP["$label"]="$id"
done

# Opción extra para cambiar solo el estilo de Rofi al clásico OMORI o Moderno
ROFI_CONF="$DOTFILES/rofi/config.rasi"
if grep -q 'omori\.rasi' "$ROFI_CONF" 2>/dev/null; then
    ROFI_TOGGLE="󰀻  Rofi: Cambiar a tema Moderno sincronizado"
else
    ROFI_TOGGLE="󰀻  Rofi: Cambiar a tema clásico OMORI"
fi
LABELS+=("$ROFI_TOGGLE")

CHOSEN="$(printf '%s\n' "${LABELS[@]}" | rofi -dmenu -i -p "Tema" -theme-str 'window { width: 740px; }')" || exit 0
[ -z "$CHOSEN" ] && exit 0

if [ "$CHOSEN" = "$ROFI_TOGGLE" ]; then
    if grep -q 'omori\.rasi' "$ROFI_CONF"; then
        sed -i 's|@theme ".*"|@theme "./modern.rasi"|' "$ROFI_CONF"
        notify-send -u low -i preferences-desktop-theme "Rofi" "Tema Moderno sincronizado activado"
    else
        sed -i 's|@theme ".*"|@theme "./omori.rasi"|' "$ROFI_CONF"
        notify-send -u low -i preferences-desktop-theme "Rofi" "Tema clásico OMORI activado"
    fi
    exit 0
fi

TARGET_ID="${ID_MAP[$CHOSEN]:-}"
[ -z "$TARGET_ID" ] && exit 0

bash "$DOTFILES/themes/apply-theme.sh" "$TARGET_ID"
