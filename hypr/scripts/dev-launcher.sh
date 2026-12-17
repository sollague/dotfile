#!/usr/bin/env bash
# =============================================================================
# dev-launcher.sh — Lanzador Fullstack, UX y Cloud en Rofi (SUPER + ALT + D)
# Abre cualquier proyecto de ~/Proyects en Kitty + sesión Tmux preconfigurada
# (editor, servidor/Docker, git) o en VS Code.
# =============================================================================
set -euo pipefail

PROJECTS_DIR="$HOME/Proyects"
DOTFILES="$HOME/dotfiles"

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

ITEMS=(
    "  Cambiar tema del escritorio"
    "󱎫  Pomodoro: Iniciar / Pausar"
    "󰈈  Modo Zen: Alternar enfoque"
    "  Cloud & Docker: Panel en Kitty"
    "  Ver todos los atajos de Hyprland"
    "  Editar dotfiles (Tmux + Nvim)"
)

declare -A PROJ_MAP=()

if [ -d "$PROJECTS_DIR" ]; then
    while IFS= read -r dir; do
        [ -d "$dir" ] || continue
        name="$(basename "$dir")"
        # Detectar stack rápidamente para mostrar etiqueta UX
        tag="Dev"
        if [ -f "$dir/package.json" ]; then
            tag="Node/Web"
        elif [ -f "$dir/docker-compose.yml" ] || [ -f "$dir/compose.yml" ]; then
            tag="Docker"
        elif [ -f "$dir/pyproject.toml" ] || [ -f "$dir/requirements.txt" ]; then
            tag="Python"
        elif [ -f "$dir/go.mod" ]; then
            tag="Go"
        fi
        label_tmux="  $name  [$tag — Tmux]"
        label_code="󰨞  $name  [$tag — VS Code]"
        ITEMS+=("$label_tmux" "$label_code")
        PROJ_MAP["$label_tmux"]="tmux|$dir"
        PROJ_MAP["$label_code"]="code|$dir"
    done < <(find "$PROJECTS_DIR" -mindepth 1 -maxdepth 1 -type d | sort)
fi

CHOSEN="$(printf '%s\n' "${ITEMS[@]}" | rofi -dmenu -i -p "Dev Hub")" || exit 0
[ -z "$CHOSEN" ] && exit 0

case "$CHOSEN" in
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
        ;;
    "  Ver todos los atajos de Hyprland")
        exec "$DOTFILES/hypr/scripts/keybinds-help.sh"
        ;;
    "  Editar dotfiles (Tmux + Nvim)")
        open_tmux_project "$DOTFILES"
        ;;
    *)
        entry="${PROJ_MAP[$CHOSEN]:-}"
        [ -z "$entry" ] && exit 0
        kind="${entry%%|*}"
        dir="${entry#*|}"
        if [ "$kind" = "tmux" ]; then
            open_tmux_project "$dir"
        else
            setsid -f code "$dir" </dev/null >/dev/null 2>&1
        fi
        ;;
esac
