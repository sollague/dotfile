#!/usr/bin/env bash
# =============================================================================
# pomodoro.sh — Temporizador Pomodoro ligero para Waybar (0% CPU en reposo)
# Acciones:
#   status  (default) -> JSON para Waybar
#   toggle            -> Iniciar / Pausar
#   mode              -> Alternar Focus (25m) / Break (5m) / Long (15m)
#   reset             -> Reiniciar temporizador
# =============================================================================
set -euo pipefail

STATE_DIR="${XDG_RUNTIME_DIR:-/tmp}"
STATE_FILE="$STATE_DIR/waybar-pomodoro.state"

# Estado por defecto: mode|running|remaining|end_ts
read_state() {
    if [ -f "$STATE_FILE" ]; then
        IFS='|' read -r MODE RUNNING REMAINING END_TS < "$STATE_FILE" || true
    fi
    MODE="${MODE:-focus}"
    RUNNING="${RUNNING:-0}"
    REMAINING="${REMAINING:-1500}"
    END_TS="${END_TS:-0}"
}

save_state() {
    printf '%s|%s|%s|%s\n' "$MODE" "$RUNNING" "$REMAINING" "$END_TS" > "$STATE_FILE"
}

duration_for_mode() {
    case "$1" in
        focus) echo 1500 ;; # 25 min
        break) echo 300 ;;  # 5 min
        long)  echo 900 ;;  # 15 min
        *)     echo 1500 ;;
    esac
}

label_for_mode() {
    case "$1" in
        focus) echo "Focus" ;;
        break) echo "Descanso" ;;
        long)  echo "Descanso largo" ;;
        *)     echo "Focus" ;;
    esac
}

refresh_waybar() {
    pkill -RTMIN+8 waybar 2>/dev/null || true
}

printf -v NOW '%(%s)T' -1
ACTION="${1:-status}"
read_state

# Recalcular tiempo si está corriendo
if [ "$RUNNING" -eq 1 ]; then
    REMAINING=$(( END_TS - NOW ))
    if [ "$REMAINING" -le 0 ]; then
        RUNNING=0
        if [ "$MODE" = "focus" ]; then
            notify-send -u normal -i appointment-soon "Pomodoro completado" "Gran bloque de estudio. Tómate 5 min de descanso." 2>/dev/null || true
            MODE="break"
        else
            notify-send -u normal -i appointment-soon "Descanso terminado" "Listo para otro sprint de 25 min." 2>/dev/null || true
            MODE="focus"
        fi
        REMAINING="$(duration_for_mode "$MODE")"
        END_TS=0
        save_state
    fi
fi

case "$ACTION" in
    toggle)
        if [ "$RUNNING" -eq 1 ]; then
            RUNNING=0
            END_TS=0
        else
            RUNNING=1
            END_TS=$(( NOW + REMAINING ))
        fi
        save_state
        refresh_waybar
        exit 0
        ;;
    mode)
        RUNNING=0
        END_TS=0
        case "$MODE" in
            focus) MODE="break" ;;
            break) MODE="long" ;;
            *)     MODE="focus" ;;
        esac
        REMAINING="$(duration_for_mode "$MODE")"
        save_state
        refresh_waybar
        exit 0
        ;;
    reset)
        RUNNING=0
        END_TS=0
        REMAINING="$(duration_for_mode "$MODE")"
        save_state
        refresh_waybar
        exit 0
        ;;
    status|*)
        MINS=$(( REMAINING / 60 ))
        SECS=$(( REMAINING % 60 ))
        TIME_FMT="$(printf '%02d:%02d' "$MINS" "$SECS")"
        MODE_LBL="$(label_for_mode "$MODE")"

        if [ "$RUNNING" -eq 1 ]; then
            if [ "$MODE" = "focus" ]; then
                ICON="󱎫"
                CLASS="running-focus"
            else
                ICON="󰅶"
                CLASS="running-break"
            fi
            TEXT="$ICON $TIME_FMT"
            TOOLTIP="Pomodoro ($MODE_LBL activo)\nClic izq: pausar | Clic der: cambiar modo | Clic medio: reiniciar"
        else
            FULL_DUR="$(duration_for_mode "$MODE")"
            if [ "$REMAINING" -eq "$FULL_DUR" ] && [ "$MODE" = "focus" ]; then
                TEXT="󱎫"
                CLASS="idle"
            else
                TEXT="󰏤 $TIME_FMT"
                CLASS="paused"
            fi
            TOOLTIP="Pomodoro ($MODE_LBL en pausa: $TIME_FMT)\nClic izq: iniciar | Clic der: cambiar modo (25/5/15) | Clic medio: reiniciar"
        fi

        printf '{"text": "%s", "tooltip": "%s", "class": "%s"}\n' "$TEXT" "$TOOLTIP" "$CLASS"
        ;;
esac
