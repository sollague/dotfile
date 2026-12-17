#!/usr/bin/env bash
# =============================================================================
# keybinds-help.sh — Visor interactivo de atajos en Rofi (SUPER + / o SUPER+ALT+K)
# Lee directamente ~/dotfiles/hypr/hyprland.conf para estar siempre actualizado.
# =============================================================================
set -euo pipefail

CONF="$HOME/dotfiles/hypr/hyprland.conf"
[ -f "$CONF" ] || CONF="$HOME/.config/hypr/hyprland.conf"

ROFI_THEME_STR='window { width: 1040px; } listview { columns: 1; lines: 15; fixed-columns: true; layout: vertical; } element { orientation: horizontal; } element-text { horizontal-align: 0.0; font: "JetBrainsMono Nerd Font 10"; }'

python3 - "$CONF" <<'PY' | rofi -dmenu -i -no-show-icons -p "Atajos Hyprland" -no-custom -theme-str "$ROFI_THEME_STR" >/dev/null || true
import re
import sys

conf_path = sys.argv[1]
section = "General"
rows = []

bind_re = re.compile(r'^\s*bind[a-z]*\s*=\s*([^,]*),\s*([^,]+),\s*(.+)$')
comment_re = re.compile(r'^\s*#\s*---\s*(.+?)\s*---\s*$')


def clean_section(text, max_len=26):
    # Quitar aclaraciones entre paréntesis para no empujar la descripción fuera de vista
    text = re.sub(r'\s*\([^)]*\)', '', text).strip()
    if len(text) > max_len:
        return text[: max_len - 1].rstrip() + "…"
    return text


with open(conf_path, "r", encoding="utf-8") as fh:
    for raw in fh:
        line = raw.strip()
        m_sec = comment_re.match(line)
        if m_sec:
            section = clean_section(m_sec.group(1))
            continue

        m = bind_re.match(line)
        if not m:
            continue

        mods, key, rest = m.group(1).strip(), m.group(2).strip(), m.group(3).strip()
        mods = mods.replace("$mainMod", "SUPER").replace("CONTROL", "CTRL")
        combo = f"{mods} + {key}" if mods else key

        # Separar descripción opcional (# desc)
        desc = ""
        if "#" in rest:
            cmd_part, desc = rest.split("#", 1)
            rest = cmd_part.strip()
            desc = desc.strip()

        action = desc if desc else rest
        action = action.replace("exec, ", "").replace("~/.config/hypr/scripts/", "")
        rows.append((combo, section, action))

for combo, sec, action in rows:
    print(f"{combo:<22} │ {sec:<26} │ {action}")
PY
