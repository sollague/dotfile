#!/usr/bin/env bash
# =============================================================================
# bt-battery.sh — Indicador ligero de batería Bluetooth para Waybar
# Solo se muestra en Waybar cuando hay al menos un dispositivo conectado con
# reporte de batería (BlueZ Battery1 / UPower).
#
# Uso:
#   bt-battery.sh          -> JSON para Waybar (oculto si no hay dispositivos)
#   bt-battery.sh --plain  -> Salida legible para terminal
# =============================================================================
set -euo pipefail

json_escape() {
    local s="$1"
    s="${s//\\/\\\\}"
    s="${s//\"/\\\"}"
    s="${s//$'\n'/\\n}"
    printf '%s' "$s"
}

icon_for_type() {
    case "$1" in
        audio-headset|audio-headphones|audio-card)
            printf '󰋋'
            ;;
        input-mouse)
            printf '󰍽'
            ;;
        input-keyboard)
            printf '󰌌'
            ;;
        input-gaming)
            printf '󰊗'
            ;;
        phone)
            printf '󰏲'
            ;;
        *)
            printf '󰂱'
            ;;
    esac
}

upower_battery_for_mac() {
    local mac="$1"
    local mac_us="${mac//:/_}"
    local path pct

    command -v upower >/dev/null 2>&1 || return 1

    while IFS= read -r path; do
        [[ "$path" == *"$mac_us"* ]] || continue
        pct="$(upower -i "$path" 2>/dev/null | awk -F: '/percentage:/ {gsub(/[^0-9]/, "", $2); print $2; exit}')"
        if [[ "$pct" =~ ^[0-9]+$ ]]; then
            printf '%s' "$pct"
            return 0
        fi
    done < <(upower -e 2>/dev/null || true)

    return 1
}

if ! command -v bluetoothctl >/dev/null 2>&1; then
    if [ "${1:-}" = "--plain" ]; then
        echo "bluetoothctl no está disponible."
        exit 1
    fi
    printf '{"text": "", "tooltip": "", "class": "inactive"}\n'
    exit 0
fi

declare -a DEV_NAMES=()
declare -a DEV_PCTS=()
declare -a DEV_ICONS=()
declare -a DEV_TYPES=()

while IFS= read -r line; do
    [[ "$line" == Device\ * ]] || continue
    mac="$(awk '{print $2}' <<< "$line")"
    fallback_name="${line#Device "$mac" }"

    info="$(bluetoothctl info "$mac" 2>/dev/null || true)"
    [ -n "$info" ] || continue

    alias_name="$(awk -F': ' '/^\tAlias:/ {print $2; exit}' <<< "$info")"
    [ -n "$alias_name" ] || alias_name="$fallback_name"

    dev_type="$(awk -F': ' '/^\tIcon:/ {print $2; exit}' <<< "$info")"
    pct="$(awk -F'[()]' '/Battery Percentage:/ {gsub(/[^0-9]/, "", $2); print $2; exit}' <<< "$info")"

    if ! [[ "$pct" =~ ^[0-9]+$ ]]; then
        pct="$(upower_battery_for_mac "$mac" || true)"
    fi

    if [[ "$pct" =~ ^[0-9]+$ ]]; then
        DEV_NAMES+=("$alias_name")
        DEV_PCTS+=("$pct")
        DEV_TYPES+=("$dev_type")
        DEV_ICONS+=("$(icon_for_type "$dev_type")")
    fi
done < <(bluetoothctl devices Connected 2>/dev/null || true)

count="${#DEV_NAMES[@]}"

if [ "${1:-}" = "--plain" ]; then
    if [ "$count" -eq 0 ]; then
        echo "Sin dispositivos Bluetooth con reporte de batería conectados."
        exit 0
    fi
    for ((i = 0; i < count; i++)); do
        printf '%s %s: %s%%\n' "${DEV_ICONS[$i]}" "${DEV_NAMES[$i]}" "${DEV_PCTS[$i]}"
    done
    exit 0
fi

if [ "$count" -eq 0 ]; then
    printf '{"text": "", "tooltip": "", "class": "inactive"}\n'
    exit 0
fi

# Elegir dispositivo principal: priorizar audífonos/audio; si hay varios, el de menor batería
primary_idx=0
min_pct=101
has_audio=0

for ((i = 0; i < count; i++)); do
    is_audio=0
    case "${DEV_TYPES[$i]}" in
        audio-headset|audio-headphones|audio-card) is_audio=1 ;;
    esac

    if [ "$is_audio" -eq 1 ] && [ "$has_audio" -eq 0 ]; then
        has_audio=1
        primary_idx="$i"
        min_pct="${DEV_PCTS[$i]}"
    elif [ "$is_audio" -eq "$has_audio" ] && [ "${DEV_PCTS[$i]}" -lt "$min_pct" ]; then
        primary_idx="$i"
        min_pct="${DEV_PCTS[$i]}"
    fi
done

# Calcular nivel de alerta con la batería más baja entre los conectados
lowest_pct=101
for ((i = 0; i < count; i++)); do
    if [ "${DEV_PCTS[$i]}" -lt "$lowest_pct" ]; then
        lowest_pct="${DEV_PCTS[$i]}"
    fi
done

css_class="active"
if [ "$lowest_pct" -le 15 ]; then
    css_class="critical"
elif [ "$lowest_pct" -le 25 ]; then
    css_class="warning"
fi

text="${DEV_ICONS[$primary_idx]} ${DEV_PCTS[$primary_idx]}%"
if [ "$count" -gt 1 ]; then
    text+=" +$((count - 1))"
fi

tooltip="Batería Bluetooth:"
for ((i = 0; i < count; i++)); do
    tooltip+=$'\n'"  ${DEV_ICONS[$i]} ${DEV_NAMES[$i]} — ${DEV_PCTS[$i]}%"
done
tooltip+=$'\n\n'"Clic izq: menú Bluetooth | Clic der: actualizar"

printf '{"text": "%s", "tooltip": "%s", "class": "%s", "percentage": %s}\n' \
    "$(json_escape "$text")" \
    "$(json_escape "$tooltip")" \
    "$css_class" \
    "${DEV_PCTS[$primary_idx]}"
