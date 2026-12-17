#!/usr/bin/env bash
set -euo pipefail

if pgrep -x wlsunset >/dev/null 2>&1; then
    pkill -x wlsunset
    notify-send -u low -i weather-clear "Luz nocturna" "Desactivada (6500K)"
else
    # -t 4200 -T 4201 fuerza tono cálido inmediato usando gamma por hardware (0% CPU)
    nohup wlsunset -t 4200 -T 4201 >/dev/null 2>&1 &
    notify-send -u low -i weather-clear-night "Luz nocturna" "Activada (4200K)"
fi
