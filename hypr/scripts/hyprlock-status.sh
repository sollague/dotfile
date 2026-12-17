#!/usr/bin/env bash
# =============================================================================
# hyprlock-status.sh — Widgets ligeros para Hyprlock (batería dual, media, caps)
# Uso: hyprlock-status.sh <battery|media|capslock>
# =============================================================================
set -u

case "${1:-}" in
    battery)
        total_now=0
        total_full=0
        cap_sum=0
        bat_count=0
        charging=0

        for bat in /sys/class/power_supply/BAT*; do
            [ -d "$bat" ] || continue
            [ -r "$bat/present" ] && [ "$(<"$bat/present")" != "1" ] && continue

            if [ -r "$bat/status" ] && [ "$(<"$bat/status")" = "Charging" ]; then
                charging=1
            fi

            if [ -r "$bat/energy_now" ] && [ -r "$bat/energy_full" ]; then
                en=$(<"$bat/energy_now")
                ef=$(<"$bat/energy_full")
                if [ "$ef" -gt 0 ] 2>/dev/null; then
                    total_now=$((total_now + en))
                    total_full=$((total_full + ef))
                fi
            elif [ -r "$bat/charge_now" ] && [ -r "$bat/charge_full" ]; then
                cn=$(<"$bat/charge_now")
                cf=$(<"$bat/charge_full")
                if [ "$cf" -gt 0 ] 2>/dev/null; then
                    total_now=$((total_now + cn))
                    total_full=$((total_full + cf))
                fi
            fi

            if [ -r "$bat/capacity" ]; then
                cap_sum=$((cap_sum + $(<"$bat/capacity")))
                bat_count=$((bat_count + 1))
            fi
        done

        if [ "$total_full" -gt 0 ]; then
            pct=$(( (total_now * 100) / total_full ))
        elif [ "$bat_count" -gt 0 ]; then
            pct=$(( cap_sum / bat_count ))
        else
            exit 0
        fi
        [ "$pct" -gt 100 ] && pct=100

        if [ "$charging" -eq 1 ]; then
            icon="󰂄"
        elif [ "$pct" -ge 80 ]; then
            icon="󰁹"
        elif [ "$pct" -ge 50 ]; then
            icon="󰁾"
        elif [ "$pct" -ge 20 ]; then
            icon="󰁼"
        else
            icon="󰁺"
        fi
        printf '%s %d%%' "$icon" "$pct"
        ;;

    media)
        command -v playerctl >/dev/null 2>&1 || exit 0
        status="$(playerctl status 2>/dev/null || true)"
        [ "$status" = "Playing" ] || [ "$status" = "Paused" ] || exit 0

        artist="$(playerctl metadata artist 2>/dev/null || true)"
        title="$(playerctl metadata title 2>/dev/null || true)"
        [ -n "$title" ] || exit 0

        icon="󰎈"
        [ "$status" = "Paused" ] && icon="󰏤"

        if [ -n "$artist" ]; then
            text="${artist} — ${title}"
        else
            text="${title}"
        fi

        if [ "${#text}" -gt 46 ]; then
            text="${text:0:45}…"
        fi
        printf '%s  %s' "$icon" "$text"
        ;;

    capslock)
        for led in /sys/class/leds/*capslock*/brightness; do
            [ -r "$led" ] || continue
            if [ "$(<"$led")" = "1" ]; then
                printf '󰪛  CAPS LOCK'
                exit 0
            fi
        done
        ;;
esac
