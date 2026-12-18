#!/usr/bin/env bash
# =============================================================================
# dev-launcher.sh — Lanzador Fullstack, UX y Cloud en Rofi (SUPER + ALT + D)
# Menú jerárquico:
#   - Dev Hub -> Desarrollo (~/Proyects) -> Kitty / Tmux+Nvim / Zed / VS Code
#   - Dev Hub -> Bases de datos (SUPER + ALT + SHIFT + D) -> estado, start/stop/restart, CLI, logs y Docker
# =============================================================================
set -euo pipefail

PROJECTS_DIR="$HOME/Proyects"
DOTFILES="$HOME/dotfiles"

rofi_menu() {
    local prompt="$1"
    local lines="${2:-10}"
    local width="${3:-640px}"
    local theme_str="window { width: ${width}; } listview { columns: 1; lines: ${lines}; fixed-columns: true; layout: vertical; } element { orientation: horizontal; } element-text { horizontal-align: 0.0; font: \"JetBrainsMono Nerd Font 10\"; }"
    rofi -dmenu -i -no-show-icons -p "$prompt" -no-custom -theme-str "$theme_str"
}

open_kitty_terminal() {
    local dir="${1%/}"
    local raw_name="${dir##*/}"
    kitty --detach --directory "$dir" --title "term: $raw_name"
}

open_tmux_project() {
    local dir="${1%/}"
    local raw_name="${dir##*/}"
    local session="${raw_name//[^A-Za-z0-9_-]/_}"
    [ -n "$session" ] || session="dev"

    kitty --detach --directory "$dir" --title "dev: $raw_name" -- bash --noprofile --norc -c '
        session="$1"
        dir="$2"
        export PATH="$HOME/.local/bin:$HOME/.cargo/bin:$PATH"
        if ! tmux has-session -t "$session" 2>/dev/null; then
            tmux new-session -d -s "$session" -c "$dir" -n editor
            tmux new-window -t "$session:2" -c "$dir" -n dev
            tmux split-window -h -t "$session:2" -c "$dir"
            tmux new-window -t "$session:3" -c "$dir" -n git
            tmux send-keys -t "$session:1" "nvim ." C-m
            tmux select-window -t "$session:1"
        fi
        exec tmux attach -t "$session"
    ' _ "$session" "$dir"
}

open_zed() {
    local dir="$1"
    local zed_bin=""
    for candidate in zed zeditor "$HOME/.local/bin/zed"; do
        if command -v "$candidate" >/dev/null 2>&1; then
            zed_bin="$(command -v "$candidate")"
            break
        elif [ -x "$candidate" ]; then
            zed_bin="$candidate"
            break
        fi
    done

    if [ -n "$zed_bin" ]; then
        setsid -f "$zed_bin" "$dir" </dev/null >/dev/null 2>&1
    elif command -v flatpak >/dev/null 2>&1 && flatpak info dev.zed.Zed >/dev/null 2>&1; then
        setsid -f flatpak run dev.zed.Zed "$dir" </dev/null >/dev/null 2>&1
    else
        notify-send -u normal "Dev Hub" "Zed no está instalado (no se encontró 'zed' ni 'zeditor')."
    fi
}

open_vscode() {
    local dir="$1"
    if command -v code >/dev/null 2>&1; then
        setsid -f code "$dir" </dev/null >/dev/null 2>&1
    else
        notify-send -u normal "Dev Hub" "VS Code no está instalado (no se encontró 'code')."
    fi
}

STACK_TAG=""
detect_stack() {
    local dir="$1"
    if [ -f "$dir/package.json" ]; then
        STACK_TAG="Node/Web"
    elif [ -f "$dir/docker-compose.yml" ] || [ -f "$dir/compose.yml" ]; then
        STACK_TAG="Docker"
    elif [ -f "$dir/pyproject.toml" ] || [ -f "$dir/requirements.txt" ]; then
        STACK_TAG="Python"
    elif [ -f "$dir/go.mod" ]; then
        STACK_TAG="Go"
    elif [ -f "$dir/Cargo.toml" ]; then
        STACK_TAG="Rust"
    else
        STACK_TAG="Dev"
    fi
}

project_actions_menu() {
    local dir="${1%/}"
    local name="${dir##*/}"

    local -a actions=(
        "  Terminal Kitty"
        "  Tmux (3 ventanas) + Neovim"
        "󰰶  Zed"
        "󰨞  VS Code"
        "  Volver a proyectos"
    )

    local choice
    choice="$(printf '%s\n' "${actions[@]}" | rofi_menu "Abrir: $name" 6 "560px")" || exit 0
    [ -z "$choice" ] && exit 0

    case "$choice" in
        "  Terminal Kitty")
            open_kitty_terminal "$dir"
            exit 0
            ;;
        "  Tmux (3 ventanas) + Neovim")
            open_tmux_project "$dir"
            exit 0
            ;;
        "󰰶  Zed")
            open_zed "$dir"
            exit 0
            ;;
        "󰨞  VS Code")
            open_vscode "$dir"
            exit 0
            ;;
        "  Volver a proyectos")
            return 0
            ;;
    esac
}

projects_menu() {
    if [ ! -d "$PROJECTS_DIR" ]; then
        notify-send -u normal "Dev Hub" "No existe la carpeta $PROJECTS_DIR"
        exit 0
    fi

    local -a proj_items=()
    local -A proj_map=()
    local dir name label
    local prev_nullglob=0
    shopt -q nullglob && prev_nullglob=1
    shopt -s nullglob
    for dir in "$PROJECTS_DIR"/*/; do
        dir="${dir%/}"
        [ -d "$dir" ] || continue
        name="${dir##*/}"
        detect_stack "$dir"
        label="  ${name}  [${STACK_TAG}]"
        proj_items+=("$label")
        proj_map["$label"]="$dir"
    done
    [ "$prev_nullglob" -eq 0 ] && shopt -u nullglob

    if [ "${#proj_items[@]}" -eq 0 ]; then
        notify-send -u normal "Dev Hub" "No hay proyectos en $PROJECTS_DIR"
        exit 0
    fi

    proj_items+=("  Volver")
    local lines="${#proj_items[@]}"
    [ "$lines" -gt 14 ] && lines=14

    while true; do
        local chosen_proj
        chosen_proj="$(printf '%s\n' "${proj_items[@]}" | rofi_menu "Desarrollo (~/Proyects)" "$lines" "680px")" || exit 0
        [ -z "$chosen_proj" ] && exit 0

        if [ "$chosen_proj" = "  Volver" ]; then
            return 0
        fi

        local target_dir="${proj_map[$chosen_proj]:-}"
        [ -z "$target_dir" ] && exit 0

        project_actions_menu "$target_dir"
    done
}

# =============================================================================
# Bases de datos (detección sin forks + 1 sola llamada batch a systemd)
# =============================================================================

DB_SERVICES_LOADED=0
DB_DIRTY=1
declare -a DB_UNITS=()
declare -a DB_LABELS=()
declare -a DB_ICONS=()
declare -a DB_KINDS=()
declare -A DB_STATE=()
declare -A DB_ENABLED=()

unit_exists() {
    local unit="$1"
    [ -f "/usr/lib/systemd/system/$unit" ] \
        || [ -f "/etc/systemd/system/$unit" ] \
        || [ -f "/lib/systemd/system/$unit" ]
}

register_db_service() {
    DB_UNITS+=("$1")
    DB_LABELS+=("$2")
    DB_ICONS+=("$3")
    DB_KINDS+=("$4")
}

load_db_services() {
    [ "$DB_SERVICES_LOADED" -eq 1 ] && return 0
    DB_SERVICES_LOADED=1
    DB_UNITS=()
    DB_LABELS=()
    DB_ICONS=()
    DB_KINDS=()

    if unit_exists "mysqld.service"; then
        register_db_service "mysqld.service" "MySQL" "" "mysql"
    elif unit_exists "mysql.service"; then
        register_db_service "mysql.service" "MySQL" "" "mysql"
    fi

    if unit_exists "mariadb.service"; then
        register_db_service "mariadb.service" "MariaDB" "" "mariadb"
    fi

    # Detección de PostgreSQL versionado en Bash puro (sin find/sort)
    local prev_nullglob=0
    shopt -q nullglob && prev_nullglob=1
    shopt -s nullglob

    local -A pg_seen=()
    local -a pg_vers=()
    local f fname ver
    for f in /usr/lib/systemd/system/postgresql-[0-9]*.service /etc/systemd/system/postgresql-[0-9]*.service; do
        fname="${f##*/}"
        ver="${fname#postgresql-}"
        ver="${ver%.service}"
        if [[ "$ver" =~ ^[0-9]+$ ]] && [ -z "${pg_seen[$ver]:-}" ]; then
            pg_seen["$ver"]=1
            pg_vers+=("$ver")
        fi
    done
    [ "$prev_nullglob" -eq 0 ] && shopt -u nullglob

    # Orden descendente por versión numérica (ej: 19, 18, 17)
    local i j tmp
    for ((i = 1; i < ${#pg_vers[@]}; i++)); do
        tmp="${pg_vers[$i]}"
        j=$((i - 1))
        while [ "$j" -ge 0 ] && [ "${pg_vers[$j]}" -lt "$tmp" ]; do
            pg_vers[$((j + 1))]="${pg_vers[$j]}"
            j=$((j - 1))
        done
        pg_vers[$((j + 1))]="$tmp"
    done
    for ver in "${pg_vers[@]}"; do
        register_db_service "postgresql-${ver}.service" "PostgreSQL ${ver}" "" "postgres"
    done

    if unit_exists "postgresql.service"; then
        register_db_service "postgresql.service" "PostgreSQL" "" "postgres"
    fi

    if unit_exists "redis.service"; then
        register_db_service "redis.service" "Redis" "" "redis"
    elif unit_exists "valkey.service"; then
        register_db_service "valkey.service" "Valkey (Redis)" "" "redis"
    fi

    if unit_exists "mongod.service"; then
        register_db_service "mongod.service" "MongoDB" "" "mongo"
    fi

    if unit_exists "docker.service"; then
        register_db_service "docker.service" "Docker (contenedores)" "" "docker"
    fi
}

# Consulta ActiveState y UnitFileState de todos los servicios en 1 sola llamada D-Bus
refresh_db_states() {
    local -a units=("$@")
    [ "${#units[@]}" -eq 0 ] && units=("${DB_UNITS[@]}")
    [ "${#units[@]}" -eq 0 ] && return 0

    local u
    for u in "${units[@]}"; do
        DB_STATE["$u"]="inactive"
        DB_ENABLED["$u"]="disabled"
    done

    local idx=0 seen=0 line
    while IFS= read -r line; do
        if [ -z "$line" ]; then
            if [ "$seen" -eq 1 ]; then
                idx=$((idx + 1))
                seen=0
            fi
            continue
        fi
        [ "$idx" -lt "${#units[@]}" ] || break
        u="${units[$idx]}"
        seen=1
        case "$line" in
            ActiveState=*)   DB_STATE["$u"]="${line#ActiveState=}" ;;
            UnitFileState=*) DB_ENABLED["$u"]="${line#UnitFileState=}" ;;
        esac
    done < <(systemctl show --property=ActiveState,UnitFileState "${units[@]}" 2>/dev/null || true)
}

STATE_BADGE=""
set_db_state_badge() {
    case "$1" in
        active)       STATE_BADGE="● Activa" ;;
        activating)   STATE_BADGE="◐ Iniciando" ;;
        deactivating) STATE_BADGE="◐ Deteniendo" ;;
        failed)       STATE_BADGE="✖ Fallo" ;;
        *)            STATE_BADGE="○ Detenida" ;;
    esac
}

can_access_docker() {
    [ -n "${DOCKER_HOST:-}" ] || { [ -S /var/run/docker.sock ] && [ -r /var/run/docker.sock ] && [ -w /var/run/docker.sock ]; }
}

first_two_lines() {
    local text="$1"
    local line1="" line2=""
    IFS=$'\n' read -r line1 line2 _ <<< "$text" || true
    if [ -n "$line2" ]; then
        printf '%s\n%s' "$line1" "$line2"
    else
        printf '%s' "$line1"
    fi
}

POLKIT_DEV_RULE="/etc/polkit-1/rules.d/50-dev-services.rules"

run_systemctl_action() {
    local action="$1"
    local label="$2"
    shift 2
    local -a units=("$@")

    local raw_err="" rc=0
    if [ -f "$POLKIT_DEV_RULE" ] && [[ "$action" == "start" || "$action" == "stop" || "$action" == "restart" ]]; then
        raw_err="$(systemctl "$action" "${units[@]}" 2>&1)" || rc=$?
    elif command -v pkexec >/dev/null 2>&1; then
        raw_err="$(pkexec systemctl "$action" "${units[@]}" 2>&1)" || rc=$?
    else
        notify-send -u critical -h string:x-dunst-stack-tag:devhub-db "Bases de datos" "No se encontró 'pkexec' para solicitar permisos."
        return 1
    fi

    if [ "$rc" -eq 0 ]; then
        local verb
        case "$action" in
            start)   verb="iniciado" ;;
            stop)    verb="detenido" ;;
            restart) verb="reiniciado" ;;
            enable)  verb="habilitado al arranque" ;;
            disable) verb="deshabilitado al arranque" ;;
            *)       verb="actualizado" ;;
        esac
        DB_DIRTY=1
        pkill -RTMIN+9 waybar 2>/dev/null || true
        notify-send -u normal -h string:x-dunst-stack-tag:devhub-db "Bases de datos" "$label: $verb correctamente."
        return 0
    elif [ "$rc" -eq 126 ] || [ "$rc" -eq 127 ]; then
        notify-send -u low -h string:x-dunst-stack-tag:devhub-db "Bases de datos" "Acción cancelada ($label)."
        return "$rc"
    else
        DB_DIRTY=1
        pkill -RTMIN+9 waybar 2>/dev/null || true
        local err_msg=""
        [ -n "$raw_err" ] && err_msg="$(first_two_lines "$raw_err")"
        if [ -n "$err_msg" ]; then
            notify-send -u critical -h string:x-dunst-stack-tag:devhub-db "Bases de datos" "$(printf "Error al ejecutar '%s' en %s.\n%s" "$action" "$label" "$err_msg")"
        else
            notify-send -u critical -h string:x-dunst-stack-tag:devhub-db "Bases de datos" "Error al ejecutar '$action' en $label. Revisa los logs."
        fi
        return "$rc"
    fi
}

open_db_cli() {
    local unit="$1"
    local label="$2"
    local kind="$3"

    case "$kind" in
        mysql|mariadb)
            local client="mysql"
            if [ "$kind" = "mariadb" ] && command -v mariadb >/dev/null 2>&1; then
                client="mariadb"
            elif ! command -v mysql >/dev/null 2>&1 && command -v mariadb >/dev/null 2>&1; then
                client="mariadb"
            fi
            kitty --detach --title "DB CLI: $label" -- bash --noprofile --norc -c '
                client="$1"; label="$2"; unit="$3"
                echo "=== $label ($unit) ==="
                if ! systemctl is-active --quiet "$unit" 2>/dev/null; then
                    echo "Aviso: el servicio $unit está detenido."
                fi
                "$client" -u root -p || true
                echo ""
                exec zsh
            ' _ "$client" "$label" "$unit"
            ;;
        postgres)
            local pg_bin="psql"
            if [[ "$unit" =~ ^postgresql-([0-9]+)\.service$ ]]; then
                local ver="${BASH_REMATCH[1]}"
                [ -x "/usr/pgsql-${ver}/bin/psql" ] && pg_bin="/usr/pgsql-${ver}/bin/psql"
            fi
            kitty --detach --title "DB CLI: $label" -- bash --noprofile --norc -c '
                pg_bin="$1"; label="$2"; unit="$3"
                echo "=== $label ($unit) ==="
                if ! systemctl is-active --quiet "$unit" 2>/dev/null; then
                    echo "Aviso: el servicio $unit está detenido."
                fi
                sudo -u postgres "$pg_bin" || true
                echo ""
                exec zsh
            ' _ "$pg_bin" "$label" "$unit"
            ;;
        redis)
            local client="redis-cli"
            ! command -v redis-cli >/dev/null 2>&1 && command -v valkey-cli >/dev/null 2>&1 && client="valkey-cli"
            kitty --detach --title "DB CLI: $label" -- bash --noprofile --norc -c '
                client="$1"; label="$2"
                echo "=== $label ==="
                "$client" || true
                echo ""
                exec zsh
            ' _ "$client" "$label"
            ;;
        mongo)
            local client="mongosh"
            ! command -v mongosh >/dev/null 2>&1 && command -v mongo >/dev/null 2>&1 && client="mongo"
            kitty --detach --title "DB CLI: $label" -- bash --noprofile --norc -c '
                client="$1"; label="$2"
                echo "=== $label ==="
                "$client" || true
                echo ""
                exec zsh
            ' _ "$client" "$label"
            ;;
        docker)
            kitty --detach --title "Docker CLI" -- bash --noprofile --norc -c '
                if command -v lazydocker >/dev/null 2>&1; then
                    lazydocker || true
                else
                    echo "=== Contenedores Docker ==="
                    if [ -w /var/run/docker.sock ]; then
                        docker ps -a || true
                    else
                        sudo docker ps -a || true
                    fi
                fi
                echo ""
                exec zsh
            '
            ;;
    esac
}

open_db_logs() {
    local unit="$1"
    local label="$2"

    kitty --detach --title "Logs: $label" -- bash --noprofile --norc -c '
        unit="$1"; label="$2"
        echo "=== Estado de $label ($unit) ==="
        systemctl status "$unit" --no-pager -l || true
        echo ""
        echo "=== Últimos 30 eventos (journalctl) ==="
        journalctl -u "$unit" -n 30 --no-pager 2>/dev/null || sudo journalctl -u "$unit" -n 30 --no-pager || true
        echo ""
        exec zsh
    ' _ "$unit" "$label"
}

open_db_summary() {
    load_db_services
    local units_str="${DB_UNITS[*]}"

    kitty --detach --title "Bases de datos — Resumen" -- bash --noprofile --norc -c '
        echo "=== Estado de servicios de Bases de Datos ==="
        read -r -a units <<< "$1"
        idx=0; seen=0; act="inactive"; ena="disabled"
        while IFS= read -r line; do
            if [ -z "$line" ]; then
                if [ "$seen" -eq 1 ]; then
                    printf "  %-24s  estado: %-12s  arranque: %s\n" "${units[$idx]}" "$act" "$ena"
                    idx=$((idx + 1)); seen=0; act="inactive"; ena="disabled"
                fi
                continue
            fi
            seen=1
            case "$line" in
                ActiveState=*)   act="${line#ActiveState=}" ;;
                UnitFileState=*) ena="${line#UnitFileState=}" ;;
            esac
        done < <(systemctl show --property=ActiveState,UnitFileState "${units[@]}" 2>/dev/null || true)
        [ "$seen" -eq 1 ] && [ "$idx" -lt "${#units[@]}" ] && \
            printf "  %-24s  estado: %-12s  arranque: %s\n" "${units[$idx]}" "$act" "$ena"
        echo ""
        echo "=== Puertos de BD escuchando ==="
        ss -tulpn 2>/dev/null | grep -E "(:3306|:5432|:5433|:6379|:27017|Netid)" || echo "  Ningún puerto de BD escuchando."
        echo ""
        exec zsh
    ' _ "$units_str"
}

run_docker_action() {
    local action="$1"
    local cname="$2"
    local rc=0 raw_err=""

    if can_access_docker; then
        raw_err="$(docker "$action" "$cname" 2>&1 >/dev/null)" || rc=$?
    elif command -v pkexec >/dev/null 2>&1; then
        raw_err="$(pkexec docker "$action" "$cname" 2>&1 >/dev/null)" || rc=$?
    else
        notify-send -u critical -h string:x-dunst-stack-tag:devhub-db "Docker" "Sin permisos para controlar el contenedor '$cname'."
        return 1
    fi

    if [ "$rc" -eq 0 ]; then
        notify-send -u normal -h string:x-dunst-stack-tag:devhub-db "Docker" "Contenedor '$cname': $action completado."
        return 0
    elif [ "$rc" -eq 126 ] || [ "$rc" -eq 127 ]; then
        notify-send -u low -h string:x-dunst-stack-tag:devhub-db "Docker" "Acción cancelada ($cname)."
        return "$rc"
    else
        local err_msg=""
        [ -n "$raw_err" ] && err_msg="$(first_two_lines "$raw_err")"
        notify-send -u critical -h string:x-dunst-stack-tag:devhub-db "Docker" "$(printf "Error al ejecutar '%s' en '%s'.\n%s" "$action" "$cname" "$err_msg")"
        return "$rc"
    fi
}

docker_container_actions_menu() {
    local cname="$1"
    local cstate="$2"

    while true; do
        local badge="○ Detenido"
        [ "$cstate" = "running" ] && badge="● Activo"

        local -a actions=()
        if [ "$cstate" = "running" ]; then
            actions+=(
                "󰓛  Detener contenedor"
                "󰜉  Reiniciar contenedor"
                "  Abrir shell en contenedor"
            )
        else
            actions+=("󰐊  Iniciar contenedor")
        fi
        actions+=(
            "󰌑  Ver logs en vivo (Kitty)"
            "  Volver a contenedores"
        )

        local choice
        choice="$(printf '%s\n' "${actions[@]}" | rofi_menu "Docker: $cname [$badge]" "${#actions[@]}" "600px")" || exit 0
        [ -z "$choice" ] && exit 0

        case "$choice" in
            "󰐊  Iniciar contenedor")
                run_docker_action start "$cname" && cstate="running" || true
                ;;
            "󰓛  Detener contenedor")
                run_docker_action stop "$cname" && cstate="exited" || true
                ;;
            "󰜉  Reiniciar contenedor")
                run_docker_action restart "$cname" && cstate="running" || true
                ;;
            "  Abrir shell en contenedor")
                kitty --detach --title "Docker shell: $cname" -- bash --noprofile --norc -c '
                    cname="$1"
                    if [ -w /var/run/docker.sock ]; then
                        docker exec -it "$cname" sh -c "command -v bash >/dev/null && exec bash || exec sh" || true
                    else
                        sudo docker exec -it "$cname" sh -c "command -v bash >/dev/null && exec bash || exec sh" || true
                    fi
                    exec zsh
                ' _ "$cname"
                exit 0
                ;;
            "󰌑  Ver logs en vivo (Kitty)")
                kitty --detach --title "Docker logs: $cname" -- bash --noprofile --norc -c '
                    cname="$1"
                    if [ -w /var/run/docker.sock ]; then
                        docker logs -f --tail=100 "$cname" || true
                    else
                        sudo docker logs -f --tail=100 "$cname" || true
                    fi
                    exec zsh
                ' _ "$cname"
                exit 0
                ;;
            "  Volver a contenedores")
                return 0
                ;;
        esac
    done
}

docker_containers_menu() {
    while true; do
        local list_out=""
        if can_access_docker; then
            list_out="$(docker ps -a --format '{{.Names}}|{{.State}}|{{.Image}}' 2>/dev/null || true)"
        elif command -v pkexec >/dev/null 2>&1; then
            list_out="$(pkexec docker ps -a --format '{{.Names}}|{{.State}}|{{.Image}}' 2>/dev/null || true)"
        fi

        local -a items=()
        local -A cmap_name=()
        local -A cmap_state=()

        local cname cstate cimage badge label
        while IFS='|' read -r cname cstate cimage; do
            [ -n "$cname" ] || continue
            badge="○ Detenido"
            [ "$cstate" = "running" ] && badge="● Activo  "
            printf -v label '  %-22s  [%s]  %s' "$cname" "$badge" "$cimage"
            items+=("$label")
            cmap_name["$label"]="$cname"
            cmap_state["$label"]="$cstate"
        done <<< "$list_out"

        if [ "${#items[@]}" -eq 0 ]; then
            notify-send -u normal -h string:x-dunst-stack-tag:devhub-db "Docker" "No hay contenedores creados (o se canceló el permiso)."
            return 0
        fi

        items+=("  Volver a bases de datos")
        local lines="${#items[@]}"
        [ "$lines" -gt 12 ] && lines=12

        local chosen
        chosen="$(printf '%s\n' "${items[@]}" | rofi_menu "Contenedores Docker" "$lines" "740px")" || exit 0
        [ -z "$chosen" ] && exit 0
        [ "$chosen" = "  Volver a bases de datos" ] && return 0

        docker_container_actions_menu "${cmap_name[$chosen]}" "${cmap_state[$chosen]}"
    done
}

db_service_menu() {
    local unit="$1"
    local label="$2"
    local kind="$3"

    while true; do
        local state="${DB_STATE[$unit]:-inactive}"
        local enabled="${DB_ENABLED[$unit]:-disabled}"
        set_db_state_badge "$state"

        local -a actions=()
        if [ "$state" = "active" ]; then
            actions+=(
                "󰓛  Detener servicio"
                "󰜉  Reiniciar servicio"
            )
        else
            actions+=("󰐊  Iniciar servicio")
        fi

        if [ "$kind" = "docker" ]; then
            [ "$state" = "active" ] && actions+=("  Gestionar contenedores Docker")
            actions+=("  Abrir panel / CLI en Kitty")
        else
            actions+=("  Abrir consola CLI")
        fi

        actions+=("󰌑  Ver estado y logs (Kitty)")

        if [ "$enabled" = "enabled" ]; then
            actions+=("󰔡  Inicio automático: Activado (clic para desactivar)")
        else
            actions+=("󰔢  Inicio automático: Desactivado (clic para activar)")
        fi

        actions+=("  Volver a bases de datos")

        local choice
        choice="$(printf '%s\n' "${actions[@]}" | rofi_menu "$label [$STATE_BADGE]" "${#actions[@]}" "640px")" || exit 0
        [ -z "$choice" ] && exit 0

        case "$choice" in
            "󰐊  Iniciar servicio")
                run_systemctl_action start "$label" "$unit" || true
                if [ "$DB_DIRTY" -eq 1 ]; then
                    refresh_db_states "$unit"
                    DB_DIRTY=0
                fi
                ;;
            "󰓛  Detener servicio")
                run_systemctl_action stop "$label" "$unit" || true
                if [ "$DB_DIRTY" -eq 1 ]; then
                    refresh_db_states "$unit"
                    DB_DIRTY=0
                fi
                ;;
            "󰜉  Reiniciar servicio")
                run_systemctl_action restart "$label" "$unit" || true
                if [ "$DB_DIRTY" -eq 1 ]; then
                    refresh_db_states "$unit"
                    DB_DIRTY=0
                fi
                ;;
            "  Gestionar contenedores Docker")
                docker_containers_menu
                ;;
            "  Abrir consola CLI"|"  Abrir panel / CLI en Kitty")
                open_db_cli "$unit" "$label" "$kind"
                exit 0
                ;;
            "󰌑  Ver estado y logs (Kitty)")
                open_db_logs "$unit" "$label"
                exit 0
                ;;
            "󰔡  Inicio automático: Activado (clic para desactivar)")
                run_systemctl_action disable "$label" "$unit" || true
                if [ "$DB_DIRTY" -eq 1 ]; then
                    refresh_db_states "$unit"
                    DB_DIRTY=0
                fi
                ;;
            "󰔢  Inicio automático: Desactivado (clic para activar)")
                run_systemctl_action enable "$label" "$unit" || true
                if [ "$DB_DIRTY" -eq 1 ]; then
                    refresh_db_states "$unit"
                    DB_DIRTY=0
                fi
                ;;
            "  Volver a bases de datos")
                return 0
                ;;
        esac
    done
}

databases_menu() {
    load_db_services

    if [ "${#DB_UNITS[@]}" -eq 0 ]; then
        notify-send -u normal "Bases de datos" "No se detectaron servicios de bases de datos instalados."
        return 0
    fi

    DB_DIRTY=1
    while true; do
        if [ "$DB_DIRTY" -eq 1 ]; then
            refresh_db_states
            DB_DIRTY=0
        fi

        local -a items=()
        local -a active_units=()
        local -A map_idx=()
        local docker_active=0

        local i unit label icon kind state row
        for ((i = 0; i < ${#DB_UNITS[@]}; i++)); do
            unit="${DB_UNITS[$i]}"
            label="${DB_LABELS[$i]}"
            icon="${DB_ICONS[$i]}"
            kind="${DB_KINDS[$i]}"
            state="${DB_STATE[$unit]:-inactive}"
            set_db_state_badge "$state"
            if [ "$state" = "active" ]; then
                active_units+=("$unit")
                [ "$kind" = "docker" ] && docker_active=1
            fi
            printf -v row '%s  %-24s  [%s]' "$icon" "$label" "$STATE_BADGE"
            items+=("$row")
            map_idx["$row"]="$i"
        done

        if [ "$docker_active" -eq 1 ] && command -v docker >/dev/null 2>&1; then
            printf -v row '  %-24s  [%s]' "Contenedores Docker" "gestionar"
            items+=("$row")
        fi

        if [ "${#active_units[@]}" -gt 0 ]; then
            items+=("󰓛  Detener todos los servicios activos (${#active_units[@]})")
        fi

        items+=(
            "󰌑  Resumen de servicios y puertos (Kitty)"
            "  Volver"
        )

        local lines="${#items[@]}"
        [ "$lines" -gt 14 ] && lines=14

        local chosen
        chosen="$(printf '%s\n' "${items[@]}" | rofi_menu "Bases de datos" "$lines" "680px")" || exit 0
        [ -z "$chosen" ] && exit 0

        if [ "$chosen" = "  Volver" ]; then
            return 0
        elif [ "$chosen" = "󰌑  Resumen de servicios y puertos (Kitty)" ]; then
            open_db_summary
            exit 0
        elif [[ "$chosen" == "󰓛  Detener todos los servicios activos ("* ]]; then
            run_systemctl_action stop "Servicios activos" "${active_units[@]}" || true
        elif [[ "$chosen" == "  Contenedores Docker"* ]]; then
            docker_containers_menu
        elif [ -n "${map_idx[$chosen]:-}" ]; then
            i="${map_idx[$chosen]}"
            db_service_menu "${DB_UNITS[$i]}" "${DB_LABELS[$i]}" "${DB_KINDS[$i]}"
        fi
    done
}

main_menu() {
    local -a items=(
        "  Desarrollo"
        "󰆼  Bases de datos"
        "  Cambiar tema del escritorio"
        "󱎫  Pomodoro: Iniciar / Pausar"
        "󰈈  Modo Zen: Alternar enfoque"
        "  Cloud & Docker: Panel en Kitty"
        "  Ver todos los atajos de Hyprland"
        "  Editar dotfiles (Tmux + Nvim)"
    )

    while true; do
        local chosen
        chosen="$(printf '%s\n' "${items[@]}" | rofi_menu "Dev Hub" "${#items[@]}" "640px")" || exit 0
        [ -z "$chosen" ] && exit 0

        case "$chosen" in
            "  Desarrollo")
                projects_menu
                ;;
            "󰆼  Bases de datos")
                databases_menu
                ;;
            "  Cambiar tema del escritorio")
                exec "$DOTFILES/hypr/scripts/theme-picker.sh"
                ;;
            "󱎫  Pomodoro: Iniciar / Pausar")
                exec "$DOTFILES/waybar/scripts/pomodoro.sh" toggle
                ;;
            "󰈈  Modo Zen: Alternar enfoque")
                exec "$DOTFILES/hypr/scripts/zen-mode.sh"
                ;;
            "  Cloud & Docker: Panel en Kitty")
                kitty --detach --title "Cloud & Docker" -- bash --noprofile --norc -c '
                    echo "=== Docker Status ==="
                    docker ps -a 2>/dev/null || echo "Docker daemon no activo (usa: sudo systemctl start docker)"
                    echo ""
                    echo "=== Puertos escuchando ==="
                    ss -tulpn 2>/dev/null | head -n 15
                    exec zsh
                '
                exit 0
                ;;
            "  Ver todos los atajos de Hyprland")
                exec "$DOTFILES/hypr/scripts/keybinds-help.sh"
                ;;
            "  Editar dotfiles (Tmux + Nvim)")
                open_tmux_project "$DOTFILES"
                exit 0
                ;;
        esac
    done
}

case "${1:-}" in
    --db|db|--databases)
        databases_menu
        main_menu
        ;;
    --projects|projects)
        projects_menu
        main_menu
        ;;
    *)
        main_menu
        ;;
esac
