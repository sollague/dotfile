#!/usr/bin/env bash
# =============================================================================
# dev-launcher.sh — Lanzador Fullstack, UX y Cloud en Rofi (SUPER + ALT + D)
# Menú jerárquico: Dev Hub -> Desarrollo (~/Proyects) -> 4 formas de abrir:
#   1) Terminal Kitty simple
#   2) Tmux (3 ventanas) + Neovim
#   3) Zed
#   4) VS Code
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
    local dir="$1"
    local raw_name
    raw_name="$(basename "$dir")"
    kitty --detach --directory "$dir" --title "term: $raw_name"
}

open_tmux_project() {
    local dir="$1"
    local raw_name
    raw_name="$(basename "$dir")"
    # Nombre seguro para sesión tmux
    local session
    session="$(printf '%s' "$raw_name" | tr -cs 'A-Za-z0-9_-' '_')"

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

detect_stack() {
    local dir="$1"
    if [ -f "$dir/package.json" ]; then
        printf 'Node/Web'
    elif [ -f "$dir/docker-compose.yml" ] || [ -f "$dir/compose.yml" ]; then
        printf 'Docker'
    elif [ -f "$dir/pyproject.toml" ] || [ -f "$dir/requirements.txt" ]; then
        printf 'Python'
    elif [ -f "$dir/go.mod" ]; then
        printf 'Go'
    elif [ -f "$dir/Cargo.toml" ]; then
        printf 'Rust'
    else
        printf 'Dev'
    fi
}

project_actions_menu() {
    local dir="$1"
    local name
    name="$(basename "$dir")"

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

    while true; do
        local -a proj_items=()
        local -A proj_map=()

        while IFS= read -r dir; do
            [ -d "$dir" ] || continue
            local name tag label
            name="$(basename "$dir")"
            tag="$(detect_stack "$dir")"
            label="  ${name}  [${tag}]"
            proj_items+=("$label")
            proj_map["$label"]="$dir"
        done < <(find "$PROJECTS_DIR" -mindepth 1 -maxdepth 1 -type d | sort)

        if [ "${#proj_items[@]}" -eq 0 ]; then
            notify-send -u normal "Dev Hub" "No hay proyectos en $PROJECTS_DIR"
            exit 0
        fi

        proj_items+=("  Volver")

        local lines="${#proj_items[@]}"
        [ "$lines" -gt 14 ] && lines=14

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

main_menu() {
    local -a items=(
        "  Desarrollo"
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

main_menu
