#!/usr/bin/env bash
# =============================================================================
# db-status.sh — Indicador ligero de servicios de BD activos para Waybar
# Solo se muestra en Waybar cuando hay al menos un servicio activo.
# Uso:
#   db-status.sh             -> JSON para Waybar (oculto si no hay BDs activas)
#   db-status.sh --stop-all  -> Detiene todos los servicios de BD activos
# =============================================================================
set -euo pipefail

POLKIT_RULE="/etc/polkit-1/rules.d/50-dev-services.rules"

declare -a UNITS=()
declare -a LABELS=()

unit_exists() {
    local u="$1"
    [ -f "/usr/lib/systemd/system/$u" ] \
        || [ -f "/etc/systemd/system/$u" ] \
        || [ -f "/lib/systemd/system/$u" ]
}

detect_units() {
    if unit_exists "mysqld.service"; then
        UNITS+=("mysqld.service"); LABELS+=("MySQL")
    elif unit_exists "mysql.service"; then
        UNITS+=("mysql.service"); LABELS+=("MySQL")
    fi

    if unit_exists "mariadb.service"; then
        UNITS+=("mariadb.service"); LABELS+=("MariaDB")
    fi

    local prev_nullglob=0
    shopt -q nullglob && prev_nullglob=1
    shopt -s nullglob

    local -A pg_seen=()
    local f fname ver
    for f in /usr/lib/systemd/system/postgresql-[0-9]*.service /etc/systemd/system/postgresql-[0-9]*.service; do
        fname="${f##*/}"
        ver="${fname#postgresql-}"
        ver="${ver%.service}"
        if [[ "$ver" =~ ^[0-9]+$ ]] && [ -z "${pg_seen[$ver]:-}" ]; then
            pg_seen["$ver"]=1
            UNITS+=("postgresql-${ver}.service")
            LABELS+=("PostgreSQL ${ver}")
        fi
    done
    [ "$prev_nullglob" -eq 0 ] && shopt -u nullglob

    if unit_exists "postgresql.service"; then
        UNITS+=("postgresql.service"); LABELS+=("PostgreSQL")
    fi

    if unit_exists "redis.service"; then
        UNITS+=("redis.service"); LABELS+=("Redis")
    elif unit_exists "valkey.service"; then
        UNITS+=("valkey.service"); LABELS+=("Valkey")
    fi

    if unit_exists "mongod.service"; then
        UNITS+=("mongod.service"); LABELS+=("MongoDB")
    fi

    if unit_exists "docker.service"; then
        UNITS+=("docker.service"); LABELS+=("Docker")
    fi
}

json_escape() {
    local s="$1"
    s="${s//\\/\\\\}"
    s="${s//\"/\\\"}"
    s="${s//$'\n'/\\n}"
    printf '%s' "$s"
}

detect_units

if [ "${#UNITS[@]}" -eq 0 ]; then
    [ "${1:-}" = "--stop-all" ] && exit 0
    printf '{"text": "", "tooltip": "", "class": "inactive"}\n'
    exit 0
fi

# 1 sola consulta batch a systemd
declare -a ACTIVE_UNITS=()
declare -a ACTIVE_LABELS=()

idx=0
seen=0
while IFS= read -r line; do
    if [ -z "$line" ]; then
        if [ "$seen" -eq 1 ]; then
            idx=$((idx + 1))
            seen=0
        fi
        continue
    fi
    [ "$idx" -lt "${#UNITS[@]}" ] || break
    seen=1
    if [ "$line" = "ActiveState=active" ]; then
        ACTIVE_UNITS+=("${UNITS[$idx]}")
        ACTIVE_LABELS+=("${LABELS[$idx]}")
    fi
done < <(systemctl show --property=ActiveState "${UNITS[@]}" 2>/dev/null || true)

if [ "${1:-}" = "--stop-all" ]; then
    if [ "${#ACTIVE_UNITS[@]}" -eq 0 ]; then
        notify-send -u low -h string:x-dunst-stack-tag:devhub-db "Bases de datos" "No hay servicios activos." 2>/dev/null || true
        exit 0
    fi

    rc=0
    if [ -f "$POLKIT_RULE" ]; then
        systemctl stop "${ACTIVE_UNITS[@]}" 2>/dev/null || rc=$?
    elif command -v pkexec >/dev/null 2>&1; then
        pkexec systemctl stop "${ACTIVE_UNITS[@]}" 2>/dev/null || rc=$?
    else
        rc=1
    fi

    if [ "$rc" -eq 0 ]; then
        notify-send -u normal -h string:x-dunst-stack-tag:devhub-db "Bases de datos" "Servicios detenidos (${#ACTIVE_UNITS[@]})." 2>/dev/null || true
    elif [ "$rc" -ne 126 ] && [ "$rc" -ne 127 ]; then
        notify-send -u critical -h string:x-dunst-stack-tag:devhub-db "Bases de datos" "No se pudieron detener todos los servicios." 2>/dev/null || true
    fi
    pkill -RTMIN+9 waybar 2>/dev/null || true
    exit 0
fi

count="${#ACTIVE_UNITS[@]}"
if [ "$count" -eq 0 ]; then
    printf '{"text": "", "tooltip": "", "class": "inactive"}\n'
    exit 0
fi

tooltip="Servicios activos (${count}):"
for ((i = 0; i < count; i++)); do
    tooltip+=$'\n'"  ● ${ACTIVE_LABELS[$i]} (${ACTIVE_UNITS[$i]})"
done
tooltip+=$'\n\n'"Clic izq: abrir Dev Hub BDs | Clic der: detener todos"

if [ "$count" -eq 1 ]; then
    text="󰆼 ${ACTIVE_LABELS[0]}"
else
    text="󰆼 ${count} BDs"
fi

printf '{"text": "%s", "tooltip": "%s", "class": "active"}\n' \
    "$(json_escape "$text")" \
    "$(json_escape "$tooltip")"
