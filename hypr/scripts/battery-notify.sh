#!/usr/bin/env bash
# Notificaciones de batería con soporte multi-batería (ej. ThinkPad BAT0 + BAT1)
# Alertas: batería baja (15%), crítica (5%) y llena (100%)

LOW_THRESHOLD=15
CRITICAL_THRESHOLD=5
FULL_THRESHOLD=100

read_battery_state() {
    local total_energy_now=0
    local total_energy_full=0
    local energy_bats=0
    local total_charge_now=0
    local total_charge_full=0
    local charge_bats=0
    local total_cap_sum=0
    local bat_count=0

    local any_charging=0
    local any_discharging=0
    local all_full=1
    local ac_online=0

    local psu type online
    for psu in /sys/class/power_supply/*; do
        [ -d "$psu" ] || continue
        [ -r "$psu/type" ] || continue
        type=$(<"$psu/type")
        if [[ "$type" == "Mains" && -r "$psu/online" ]]; then
            online=$(<"$psu/online")
            if [[ "$online" == "1" ]]; then
                ac_online=1
            fi
        fi
    done

    local bat present st en ef cn cf cap
    for bat in /sys/class/power_supply/BAT*; do
        [ -d "$bat" ] || continue
        if [ -r "$bat/present" ]; then
            present=$(<"$bat/present")
            [[ "$present" == "1" ]] || continue
        fi
        [ -r "$bat/status" ] || continue

        bat_count=$((bat_count + 1))
        st=$(<"$bat/status")

        case "$st" in
            Charging)
                any_charging=1
                all_full=0
                ;;
            Discharging)
                any_discharging=1
                all_full=0
                ;;
            Full)
                ;;
            *)
                all_full=0
                ;;
        esac

        if [ -r "$bat/energy_now" ] && [ -r "$bat/energy_full" ]; then
            en=$(<"$bat/energy_now")
            ef=$(<"$bat/energy_full")
            total_energy_now=$((total_energy_now + en))
            total_energy_full=$((total_energy_full + ef))
            energy_bats=$((energy_bats + 1))
        elif [ -r "$bat/charge_now" ] && [ -r "$bat/charge_full" ]; then
            cn=$(<"$bat/charge_now")
            cf=$(<"$bat/charge_full")
            total_charge_now=$((total_charge_now + cn))
            total_charge_full=$((total_charge_full + cf))
            charge_bats=$((charge_bats + 1))
        fi

        if [ -r "$bat/capacity" ]; then
            cap=$(<"$bat/capacity")
            total_cap_sum=$((total_cap_sum + cap))
        fi
    done

    if [ "$bat_count" -eq 0 ]; then
        return 1
    fi

    if [ "$energy_bats" -eq "$bat_count" ] && [ "$total_energy_full" -gt 0 ]; then
        capacity=$(( (total_energy_now * 100 + total_energy_full / 2) / total_energy_full ))
    elif [ "$charge_bats" -eq "$bat_count" ] && [ "$total_charge_full" -gt 0 ]; then
        capacity=$(( (total_charge_now * 100 + total_charge_full / 2) / total_charge_full ))
    else
        capacity=$(( (total_cap_sum + bat_count / 2) / bat_count ))
    fi

    if [ "$capacity" -gt 100 ]; then
        capacity=100
    elif [ "$capacity" -lt 0 ]; then
        capacity=0
    fi

    if [ "$any_charging" -eq 1 ]; then
        status="Charging"
    elif [ "$any_discharging" -eq 1 ]; then
        status="Discharging"
    elif [ "$all_full" -eq 1 ]; then
        status="Full"
    else
        status="Not charging"
    fi

    ac_connected=$ac_online
    return 0
}

# Modo consulta rápida: battery-notify.sh --status
if [[ "${1:-}" == "--status" ]]; then
    if read_battery_state; then
        echo "${capacity}% (${status})"
        exit 0
    else
        echo "No se encontraron baterías"
        exit 1
    fi
fi

# Salir si el equipo no tiene baterías
read_battery_state || exit 0

notified_low=false
notified_critical=false
notified_full=false

while true; do
    if read_battery_state; then
        # --- Batería llena ---
        if [[ "$status" == "Full" || ( "$ac_connected" -eq 1 && "$status" != "Discharging" && "$capacity" -ge "$FULL_THRESHOLD" ) ]]; then
            if ! $notified_full; then
                notify-send -u normal -i battery-full "Batería llena" "Puedes desconectar el cargador (${capacity}%)"
                notified_full=true
            fi
        else
            notified_full=false
        fi

        # --- Batería crítica (5%) ---
        if [[ "$status" == "Discharging" && "$capacity" -le "$CRITICAL_THRESHOLD" ]]; then
            if ! $notified_critical; then
                notify-send -u critical -i battery-empty "Batería crítica" "${capacity}% — conecta el cargador ahora"
                notified_critical=true
                notified_low=true
            fi
        # --- Batería baja (15%) ---
        elif [[ "$status" == "Discharging" && "$capacity" -le "$LOW_THRESHOLD" ]]; then
            notified_critical=false
            if ! $notified_low; then
                notify-send -u critical -i battery-low "Batería baja" "${capacity}% — conecta el cargador"
                notified_low=true
            fi
        else
            notified_low=false
            notified_critical=false
        fi
    fi

    sleep 60
done
