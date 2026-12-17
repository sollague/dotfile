#!/usr/bin/env bash
# =============================================================================
# setup-rice-extras.sh — Paquetes opcionales ligeros para personalización Fedora
# Uso: sudo bash ~/dotfiles/setup-rice-extras.sh
# =============================================================================
set -euo pipefail

if [ "${EUID:-$(id -u)}" -ne 0 ]; then
    echo "Ejecuta con sudo: sudo bash $0" >&2
    exit 1
fi

echo "==> Instalando extras ligeros desde repositorios de Fedora..."
PKGS=(btop cava swaync swww)
AVAILABLE=()

for pkg in "${PKGS[@]}"; do
    if dnf list --available "$pkg" >/dev/null 2>&1 || rpm -q "$pkg" >/dev/null 2>&1; then
        AVAILABLE+=("$pkg")
    else
        echo "  - Saltando '$pkg' (no disponible en los repos actuales)"
    fi
done

if [ "${#AVAILABLE[@]}" -gt 0 ]; then
    dnf install -y "${AVAILABLE[@]}"
fi

echo ""
echo "==> Opcional (COPR para yazi / matugen si los deseas):"
echo "    sudo dnf copr enable lihaohong/yazi && sudo dnf install -y yazi"
echo ""
echo "✅ Listo. Reaplica tus dotfiles con: bash ~/dotfiles/install.sh"
