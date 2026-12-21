#!/usr/bin/env bash
# =============================================================================
# keybinds-help.sh — Visor interactivo de atajos en Rofi (SUPER + / o SUPER+ALT+K)
# Lee directamente ~/dotfiles/hypr/hyprland.lua para estar siempre actualizado.
# =============================================================================
set -euo pipefail

CONF="$HOME/dotfiles/hypr/hyprland.lua"
[ -f "$CONF" ] || CONF="$HOME/.config/hypr/hyprland.lua"

ROFI_THEME_STR='window { width: 1040px; } listview { columns: 1; lines: 15; fixed-columns: true; layout: vertical; } element { orientation: horizontal; } element-text { horizontal-align: 0.0; font: "JetBrainsMono Nerd Font 10"; }'

python3 - "$CONF" <<'PY' | rofi -dmenu -i -no-show-icons -p "Atajos Hyprland" -no-custom -theme-str "$ROFI_THEME_STR" >/dev/null || true
import re
import sys

conf_path = sys.argv[1]
section = "General"
rows = []

section_re = re.compile(r'^\s*--\s*---\s*(.+?)\s*---\s*$')
bind_re = re.compile(r'^\s*hl\.bind\(\s*(.+?),\s*(hl\.dsp\..+?)\s*\)\s*$')
desc_re = re.compile(r'(?:desc|description)\s*=\s*"([^"]+)"')


def clean_section(text, max_len=26):
    text = re.sub(r'\s*\([^)]*\)', '', text).strip()
    if len(text) > max_len:
        return text[: max_len - 1].rstrip() + "…"
    return text


def format_combo(expr):
    expr = expr.strip()
    expr = re.sub(r'mainMod\s*\.\.\s*"', '"SUPER', expr)
    expr = re.sub(r'"\s*\.\.\s*key\b', '1-0"', expr)
    expr = expr.strip('"').strip("'")
    expr = expr.replace("CONTROL", "CTRL")
    return expr


with open(conf_path, "r", encoding="utf-8") as fh:
    for raw in fh:
        line = raw.strip()
        m_sec = section_re.match(line)
        if m_sec:
            section = clean_section(m_sec.group(1))
            continue

        m = bind_re.match(line)
        if not m:
            continue

        combo = format_combo(m.group(1))
        rest = m.group(2)

        m_desc = desc_re.search(rest)
        if m_desc:
            action = m_desc.group(1)
            if " .. i" in rest:
                action = action.rstrip() + " 1-10"
        else:
            action = rest.replace("~/.config/hypr/scripts/", "")

        rows.append((combo, section, action))

for combo, sec, action in rows:
    print(f"{combo:<22} │ {sec:<26} │ {action}")
PY
