#!/usr/bin/env bash
# =============================================================================
# apply-theme.sh — Motor central de temas (Design Tokens -> Apps)
# Uso:
#   apply-theme.sh <nombre-paleta> [--no-reload]
#   apply-theme.sh --list
# =============================================================================
set -euo pipefail

DOTFILES="$HOME/dotfiles"
THEMES_DIR="$DOTFILES/themes"
PALETTES_DIR="$THEMES_DIR/palettes"
CURRENT_FILE="$THEMES_DIR/current"

if [ "${1:-}" = "--list" ]; then
    for f in "$PALETTES_DIR"/*.env; do
        [ -f "$f" ] || continue
        basename "$f" .env
    done
    exit 0
fi

THEME_ID="${1:-midnight-purple}"
NO_RELOAD="${2:-}"
PALETTE_FILE="$PALETTES_DIR/${THEME_ID}.env"

if [ ! -f "$PALETTE_FILE" ]; then
    echo "Error: paleta '$THEME_ID' no encontrada en $PALETTES_DIR" >&2
    exit 1
fi

# Cargar design tokens de la paleta
# shellcheck source=/dev/null
source "$PALETTE_FILE"

hex_strip() { printf '%s' "${1#\#}"; }

# Escritura atómica: evita que Hyprland/Waybar/Kitty lean archivos vacíos o a medias
write_atomic() {
    local target="$1"
    local tmp="${target}.tmp.$$"
    cat > "$tmp"
    mv -f "$tmp" "$target"
}

# -----------------------------------------------------------------------------
# 1. Hyprland colors.lua (Hyprland 0.57+)
# -----------------------------------------------------------------------------
write_atomic "$DOTFILES/hypr/colors.lua" <<EOF
-- Generado automáticamente por themes/apply-theme.sh — Tema: $THEME_NAME
return {
    theme_name      = "$THEME_NAME",
    bg              = "rgb($(hex_strip "$BG"))",
    bg_alt          = "rgb($(hex_strip "$BG_ALT"))",
    surface         = "rgb($(hex_strip "$SURFACE"))",
    fg              = "rgb($(hex_strip "$FG"))",
    fg_dim          = "rgb($(hex_strip "$FG_DIM"))",
    accent          = "rgb($(hex_strip "$ACCENT"))",
    accent_alt      = "rgb($(hex_strip "$ACCENT_ALT"))",
    urgent          = "rgb($(hex_strip "$URGENT"))",
    border_active   = { colors = { "rgba(${HYPR_ACTIVE_1})", "rgba(${HYPR_ACTIVE_2})" }, angle = 45 },
    border_inactive = "rgba(${HYPR_INACTIVE})",
    shadow_color    = "rgba(${HYPR_SHADOW})",
}
EOF

# -----------------------------------------------------------------------------
# 2. Waybar colors.css (@define-color tokens)
# -----------------------------------------------------------------------------
write_atomic "$DOTFILES/waybar/colors.css" <<EOF
/* Generado automáticamente por themes/apply-theme.sh — Tema: $THEME_NAME */
@define-color bg ${BG};
@define-color bg_alt ${BG_ALT};
@define-color surface ${SURFACE};
@define-color fg ${FG};
@define-color fg_dim ${FG_DIM};
@define-color fg_muted ${FG_MUTED};
@define-color accent ${ACCENT};
@define-color accent_alt ${ACCENT_ALT};
@define-color accent_dark ${ACCENT_DARK};
@define-color secondary ${SECONDARY};
@define-color cyan ${CYAN};
@define-color green ${GREEN};
@define-color yellow ${YELLOW};
@define-color urgent ${URGENT};
@define-color urgent_soft ${URGENT_SOFT};
@define-color wb_bg ${WB_BG};
@define-color wb_border ${WB_BORDER};
@define-color wb_hover ${WB_HOVER};
@define-color wb_active ${WB_ACTIVE};
@define-color wb_urgent_bg ${WB_URGENT_BG};
@define-color wb_warn_bg ${WB_WARN_BG};
EOF

# -----------------------------------------------------------------------------
# 3. Kitty colors.conf
# -----------------------------------------------------------------------------
write_atomic "$DOTFILES/kitty/colors.conf" <<EOF
# Generado automáticamente por themes/apply-theme.sh — Tema: $THEME_NAME
background            ${BG}
foreground            ${FG}
selection_background  ${SURFACE}
selection_foreground  ${FG}
cursor                ${ACCENT}
cursor_text_color     ${BG}
url_color             ${ACCENT_ALT}
active_border_color   ${ACCENT}
inactive_border_color ${SURFACE}
bell_border_color     ${URGENT}

color0  ${C0}
color8  ${C8}
color1  ${C1}
color9  ${C9}
color2  ${C2}
color10 ${C10}
color3  ${C3}
color11 ${C11}
color4  ${C4}
color12 ${C12}
color5  ${C5}
color13 ${C13}
color6  ${C6}
color14 ${C14}
color7  ${C7}
color15 ${C15}

active_tab_foreground   ${BG}
active_tab_background   ${ACCENT}
inactive_tab_foreground ${FG_DIM}
inactive_tab_background ${BG_ALT}
tab_bar_background      ${BG}
EOF

# -----------------------------------------------------------------------------
# 4. Rofi colors.rasi + Power Menu colors.rasi
# -----------------------------------------------------------------------------
write_atomic "$DOTFILES/rofi/colors.rasi" <<EOF
/* Generado automáticamente por themes/apply-theme.sh — Tema: $THEME_NAME */
* {
    bg:          ${BG}eb;
    bg-solid:    ${BG};
    bg-alt:      ${BG_ALT}f2;
    surface:     ${SURFACE}f2;
    fg:          ${FG};
    fg-dim:      ${FG_DIM};
    fg-muted:    ${FG_MUTED};
    accent:      ${ACCENT};
    accent-alt:  ${ACCENT_ALT};
    secondary:   ${SECONDARY};
    urgent:      ${URGENT};
}
EOF

if [ -d "$DOTFILES/waybar/scripts/power-menu/shared" ]; then
    write_atomic "$DOTFILES/waybar/scripts/power-menu/shared/colors.rasi" <<EOF
* {
    background:     ${BG}f0;
    background-alt: ${SURFACE}f0;
    foreground:     ${FG}ff;
    selected:       ${ACCENT_ALT}ff;
    active:         ${ACCENT}ff;
    urgent:         ${URGENT}ff;
}
EOF
fi

# -----------------------------------------------------------------------------
# 5. Dunst (notificaciones minimalistas con la paleta activa)
# -----------------------------------------------------------------------------
mkdir -p "$DOTFILES/dunst"
write_atomic "$DOTFILES/dunst/dunstrc" <<EOF
# Generado automáticamente por themes/apply-theme.sh — Tema: $THEME_NAME
[global]
    monitor = 0
    follow = mouse
    width = (260, 360)
    height = (0, 140)
    origin = top-right
    offset = (12, 46)
    scale = 0
    notification_limit = 4

    progress_bar = true
    progress_bar_height = 6
    progress_bar_frame_width = 0
    progress_bar_min_width = 160
    progress_bar_max_width = 320
    progress_bar_corner_radius = 3

    indicate_hidden = yes
    transparency = 8
    separator_height = 2
    padding = 12
    horizontal_padding = 14
    text_icon_padding = 12
    frame_width = 2
    frame_color = "${ACCENT}"
    gap_size = 6
    separator_color = frame
    sort = yes

    font = JetBrainsMono Nerd Font 10
    line_height = 2
    markup = full
    format = "<b>%s</b>\n<span size='small' foreground='${FG_DIM}'>%b</span>"
    alignment = left
    vertical_alignment = center
    show_age_threshold = 60
    ellipsize = middle
    ignore_newline = no
    stack_duplicates = true
    hide_duplicate_count = false
    show_indicators = yes

    enable_recursive_icon_lookup = true
    icon_theme = "Papirus-Dark, Adwaita"
    icon_position = left
    min_icon_size = 24
    max_icon_size = 42
    corner_radius = 10

    mouse_left_click = close_current
    mouse_middle_click = do_action, close_current
    mouse_right_click = close_all

[urgency_low]
    background = "${BG}"
    foreground = "${FG}"
    frame_color = "${SURFACE}"
    highlight = "${ACCENT}"
    timeout = 4

[urgency_normal]
    background = "${BG}"
    foreground = "${FG}"
    frame_color = "${ACCENT}"
    highlight = "${ACCENT}"
    timeout = 6

[urgency_critical]
    background = "${BG_ALT}"
    foreground = "${FG}"
    frame_color = "${URGENT}"
    highlight = "${URGENT}"
    timeout = 0
EOF

# -----------------------------------------------------------------------------
# 6. Tmux colors.conf
# -----------------------------------------------------------------------------
mkdir -p "$DOTFILES/tmux"
write_atomic "$DOTFILES/tmux/colors.conf" <<EOF
# Generado automáticamente por themes/apply-theme.sh — Tema: $THEME_NAME
set -g @theme_bg "${BG}"
set -g @theme_bg_alt "${BG_ALT}"
set -g @theme_surface "${SURFACE}"
set -g @theme_fg "${FG}"
set -g @theme_fg_dim "${FG_DIM}"
set -g @theme_accent "${ACCENT}"
set -g @theme_accent_alt "${ACCENT_ALT}"
set -g @theme_green "${GREEN}"
set -g @theme_yellow "${YELLOW}"
set -g @theme_urgent "${URGENT}"

set -g status-style "bg=${BG},fg=${FG}"
set -g pane-border-style "fg=${SURFACE}"
set -g pane-active-border-style "fg=${ACCENT}"
set -g message-style "bg=${SURFACE},fg=${ACCENT},bold"
set -g message-command-style "bg=${SURFACE},fg=${YELLOW},bold"
set -g mode-style "bg=${SURFACE},fg=${ACCENT},bold"

set -g status-left "#[bg=${ACCENT},fg=${BG},bold]  #S #[bg=${BG},fg=${ACCENT}] "
set -g status-right "#[fg=${FG_DIM}] %H:%M #[bg=${SURFACE},fg=${ACCENT},bold] #{b:pane_current_path} "
setw -g window-status-format "#[fg=${FG_DIM}] #I:#W "
setw -g window-status-current-format "#[bg=${SURFACE},fg=${ACCENT},bold] #I:#W "
EOF

# -----------------------------------------------------------------------------
# 7. Hyprlock colors.conf (sourced desde hyprlock.conf)
# -----------------------------------------------------------------------------
write_atomic "$DOTFILES/hypr/hyprlock-colors.conf" <<EOF
# Generado automáticamente por themes/apply-theme.sh — Tema: $THEME_NAME
\$lock_bg = rgba($(hex_strip "$BG")ff)
\$lock_inner = rgba($(hex_strip "$BG")e0)
\$lock_fg = rgba($(hex_strip "$FG")ff)
\$lock_accent = rgba($(hex_strip "$ACCENT")ff)
\$lock_accent_alt = rgba($(hex_strip "$ACCENT_ALT")ff)
\$lock_dim = rgba($(hex_strip "$FG_DIM")ff)
\$lock_urgent = rgba($(hex_strip "$URGENT")ff)
EOF

# -----------------------------------------------------------------------------
# 8. Neovim (LazyVim colorscheme)
# -----------------------------------------------------------------------------
if [ -z "${NVIM_THEME:-}" ]; then
    case "$THEME_ID" in
        catppuccin-mocha) NVIM_THEME="catppuccin" ;;
        gruvbox-material) NVIM_THEME="gruvbox-material" ;;
        nord-frost)       NVIM_THEME="nord" ;;
        rose-pine)        NVIM_THEME="rose-pine" ;;
        midnight-purple)  NVIM_THEME="tokyonight-night" ;;
        tokyo-night|*)    NVIM_THEME="tokyonight" ;;
    esac
fi

if [ -d "$DOTFILES/nvim/lua/plugins" ]; then
    write_atomic "$DOTFILES/nvim/lua/plugins/theme-active.lua" <<EOF
-- Generado automáticamente por themes/apply-theme.sh — Tema: $THEME_NAME
return {
  {
    "LazyVim/LazyVim",
    opts = {
      colorscheme = "${NVIM_THEME}",
    },
  },
}
EOF
fi

# -----------------------------------------------------------------------------
# 9. Fastfetch (config compacto para 1366x768 con colores de la paleta)
# -----------------------------------------------------------------------------
mkdir -p "$DOTFILES/fastfetch"
write_atomic "$DOTFILES/fastfetch/config.jsonc" <<EOF
// Generado automáticamente por themes/apply-theme.sh — Tema: $THEME_NAME
{
  "\$schema": "https://github.com/fastfetch-cli/fastfetch/raw/dev/doc/json_schema.json",
  "logo": {
    "type": "small",
    "padding": {
      "top": 1,
      "left": 2,
      "right": 3
    },
    "color": {
      "1": "${ACCENT}",
      "2": "${ACCENT_ALT}"
    }
  },
  "display": {
    "separator": "  ",
    "color": {
      "keys": "${ACCENT}",
      "title": "${ACCENT_ALT}",
      "separator": "${FG_MUTED}",
      "output": "${FG}"
    }
  },
  "modules": [
    {
      "type": "title",
      "format": "{user-name-colored}@{host-name-colored}"
    },
    {
      "type": "custom",
      "format": "──────────────────────────────"
    },
    { "type": "os",       "key": "󰣛 OS      " },
    { "type": "kernel",   "key": "󰌽 Kernel  " },
    { "type": "wm",       "key": "󱂬 WM      " },
    { "type": "terminal", "key": "󰆍 Term    " },
    { "type": "shell",    "key": "󰞷 Shell   " },
    { "type": "cpu",      "key": "󰻠 CPU     ", "format": "{name}" },
    { "type": "memory",   "key": "󰍛 RAM     " },
    { "type": "battery",  "key": "󰁹 Batería " },
    { "type": "uptime",   "key": "󰅐 Uptime  " },
    {
      "type": "custom",
      "format": "Tema activo: ${THEME_NAME}"
    },
    "break",
    {
      "type": "colors",
      "symbol": "circle"
    }
  ]
}
EOF

# -----------------------------------------------------------------------------
# 10. Btop (tema sincronizado con la paleta activa)
# -----------------------------------------------------------------------------
mkdir -p "$DOTFILES/btop/themes"
write_atomic "$DOTFILES/btop/themes/dotfiles.theme" <<EOF
# Generado automáticamente por themes/apply-theme.sh — Tema: $THEME_NAME
theme[main_bg]="${BG}"
theme[main_fg]="${FG}"
theme[title]="${FG}"
theme[hi_fg]="${ACCENT}"
theme[selected_bg]="${SURFACE}"
theme[selected_fg]="${ACCENT}"
theme[inactive_fg]="${FG_MUTED}"
theme[graph_text]="${FG_DIM}"
theme[meter_bg]="${SURFACE}"
theme[proc_misc]="${SECONDARY}"
theme[cpu_box]="${ACCENT}"
theme[mem_box]="${CYAN}"
theme[net_box]="${SECONDARY}"
theme[proc_box]="${ACCENT_ALT}"
theme[div_line]="${SURFACE}"
theme[temp_start]="${GREEN}"
theme[temp_mid]="${YELLOW}"
theme[temp_end]="${URGENT}"
theme[cpu_start]="${CYAN}"
theme[cpu_mid]="${ACCENT}"
theme[cpu_end]="${URGENT}"
theme[free_start]="${GREEN}"
theme[free_mid]="${CYAN}"
theme[free_end]="${SECONDARY}"
theme[cached_start]="${SECONDARY}"
theme[cached_mid]="${ACCENT}"
theme[cached_end]="${ACCENT_ALT}"
theme[available_start]="${GREEN}"
theme[available_mid]="${YELLOW}"
theme[available_end]="${URGENT}"
theme[used_start]="${ACCENT}"
theme[used_mid]="${ACCENT_ALT}"
theme[used_end]="${URGENT}"
theme[download_start]="${CYAN}"
theme[download_mid]="${SECONDARY}"
theme[download_end]="${ACCENT}"
theme[upload_start]="${GREEN}"
theme[upload_mid]="${YELLOW}"
theme[upload_end]="${URGENT}"
theme[process_start]="${CYAN}"
theme[process_mid]="${ACCENT}"
theme[process_end]="${URGENT}"
EOF

if [ ! -f "$DOTFILES/btop/btop.conf" ]; then
    cat > "$DOTFILES/btop/btop.conf" <<EOF
color_theme = "dotfiles"
theme_background = False
truecolor = True
rounded_corners = True
graph_symbol = "braille"
shown_boxes = "cpu mem net proc"
update_ms = 1500
proc_sorting = "cpu lazy"
proc_tree = False
EOF
fi

# -----------------------------------------------------------------------------
# 11. GTK3 / GTK4 acentos de color suaves (compatible con Adwaita-dark)
# -----------------------------------------------------------------------------
mkdir -p "$DOTFILES/gtk"
write_atomic "$DOTFILES/gtk/gtk.css" <<EOF
/* Generado automáticamente por themes/apply-theme.sh — Tema: $THEME_NAME */
@define-color accent_color ${ACCENT};
@define-color accent_bg_color ${ACCENT_ALT};
@define-color accent_fg_color ${BG};
@define-color theme_selected_bg_color ${ACCENT_ALT};
@define-color theme_selected_fg_color ${BG};
EOF

# Guardar estado activo
printf '%s\n' "$THEME_ID" > "$CURRENT_FILE"

# -----------------------------------------------------------------------------
# 12. Recarga en caliente (solo si hay sesión activa y no se pasó --no-reload)
# -----------------------------------------------------------------------------
if [ "$NO_RELOAD" != "--no-reload" ]; then
    # Hyprland
    if [ -n "${HYPRLAND_INSTANCE_SIGNATURE:-}" ] && command -v hyprctl >/dev/null 2>&1; then
        hyprctl reload >/dev/null 2>&1 || true
    fi

    # Waybar (SIGUSR2 recarga CSS en vivo sin reiniciar)
    if pgrep -x waybar >/dev/null 2>&1; then
        pkill -SIGUSR2 waybar 2>/dev/null || true
    fi

    # Kitty (SIGUSR1 recarga config/colores en todas las ventanas abiertas)
    if pgrep -x kitty >/dev/null 2>&1; then
        pkill -USR1 kitty 2>/dev/null || true
    fi

    # Dunst (recarga en vivo sin cortar DBus si dunstctl está disponible)
    if pgrep -x dunst >/dev/null 2>&1; then
        if command -v dunstctl >/dev/null 2>&1; then
            dunstctl reload >/dev/null 2>&1 || true
        else
            pkill -x dunst 2>/dev/null || true
            nohup dunst >/dev/null 2>&1 &
            sleep 0.2
        fi
    fi

    # Tmux
    if command -v tmux >/dev/null 2>&1 && tmux list-sessions >/dev/null 2>&1; then
        tmux source-file "$HOME/.tmux.conf" >/dev/null 2>&1 || true
    fi

    # Neovim: el nuevo colorscheme se aplica automáticamente al abrir LazyVim (lua/plugins/theme-active.lua)

    # Notificación de confirmación
    if command -v notify-send >/dev/null 2>&1 && [ -n "${WAYLAND_DISPLAY:-}" ]; then
        notify-send -u low -i preferences-desktop-theme "Tema aplicado: $THEME_NAME" "$THEME_DESC" >/dev/null 2>&1 || true
    fi
fi

echo "✓ Tema aplicado: $THEME_NAME ($THEME_ID)"
