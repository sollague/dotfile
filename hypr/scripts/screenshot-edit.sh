#!/usr/bin/env bash
set -euo pipefail

if ! command -v swappy >/dev/null 2>&1; then
    notify-send -u critical "Editor de capturas" "Instala primero con: sudo ~/dotfiles/apply-opt.sh"
    exit 1
fi

AREA="$(slurp)" || exit 0
[ -z "$AREA" ] && exit 0

mkdir -p "$HOME/Pictures/Screenshots"
grim -g "$AREA" - | swappy -f -
