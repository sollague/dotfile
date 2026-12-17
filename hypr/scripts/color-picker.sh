#!/usr/bin/env bash
# =============================================================================
# color-picker.sh — Selector de color UX (HEX, RGB, HSL + Contraste WCAG 2.1)
# Uso:
#   color-picker.sh         -> Copia HEX y muestra notificación UX con WCAG
#   color-picker.sh --menu  -> Permite elegir en Rofi qué formato copiar
# =============================================================================
set -euo pipefail

MODE="${1:-copy}"

POS="$(slurp -p)" || exit 0
[ -z "$POS" ] && exit 0

INFO="$(grim -g "$POS" -t ppm - | python3 -c '
import sys, colorsys

data = sys.stdin.buffer.read()
lines = 0
i = 0
while lines < 3 and i < len(data):
    if data[i:i+1] == b"#":
        while i < len(data) and data[i:i+1] != b"\n":
            i += 1
        i += 1
        continue
    if data[i:i+1] == b"\n":
        lines += 1
    i += 1

r, g, b = data[i], data[i+1], data[i+2]
hex_val = f"#{r:02x}{g:02x}{b:02x}"
rgb_val = f"rgb({r}, {g}, {b})"

h, l, s = colorsys.rgb_to_hls(r / 255.0, g / 255.0, b / 255.0)
hsl_val = f"hsl({round(h * 360)}, {round(s * 100)}%, {round(l * 100)}%)"

def rel_lum(c):
    def chan(v):
        v = v / 255.0
        return v / 12.92 if v <= 0.03928 else ((v + 0.055) / 1.055) ** 2.4
    return 0.2126 * chan(c[0]) + 0.7152 * chan(c[1]) + 0.0722 * chan(c[2])

def contrast(c1, c2):
    l1, l2 = rel_lum(c1), rel_lum(c2)
    hi, lo = max(l1, l2), min(l1, l2)
    return (hi + 0.05) / (lo + 0.05)

def badge(ratio):
    if ratio >= 7.0:
        return "AAA"
    if ratio >= 4.5:
        return "AA"
    if ratio >= 3.0:
        return "AA-Large"
    return "Fail"

c_white = contrast((r, g, b), (255, 255, 255))
c_dark = contrast((r, g, b), (19, 17, 28))

print(f"{hex_val}|{rgb_val}|{hsl_val}|{c_white:.2f} ({badge(c_white)})|{c_dark:.2f} ({badge(c_dark)})")
')"

IFS='|' read -r HEX RGB HSL CW CD <<< "$INFO"

if [ "$MODE" = "--menu" ]; then
    CHOICE="$(printf '%s\n%s\n%s\n--color-accent: %s;\n' "$HEX" "$RGB" "$HSL" "$HEX" \
        | rofi -dmenu -i -p "Color UX" -mesg "WCAG vs Blanco: $CW  |  vs Oscuro: $CD")" || exit 0
    [ -z "$CHOICE" ] && exit 0
    printf '%s' "$CHOICE" | wl-copy
    notify-send -u low -i color-picker "Color copiado" "$CHOICE\nWCAG Blanco: $CW | Oscuro: $CD"
else
    printf '%s' "$HEX" | wl-copy
    notify-send -u low -i color-picker "UX Color: $HEX" "$RGB  |  $HSL\nWCAG Blanco: $CW  •  Oscuro: $CD"
fi
