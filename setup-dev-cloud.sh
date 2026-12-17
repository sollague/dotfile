#!/usr/bin/env bash
# =============================================================================
# setup-dev-cloud.sh — Toolkit opcional Fullstack + UX + Cloud para Fedora
# Uso: sudo bash ~/dotfiles/setup-dev-cloud.sh
# =============================================================================
set -euo pipefail

if [ "$EUID" -ne 0 ]; then
    echo "Ejecuta con sudo: sudo bash $0"
    exit 1
fi

echo "=== 1. Instalando herramientas clave de terminal y productividad ==="
dnf install -y \
    fzf \
    zsh-autosuggestions \
    zsh-syntax-highlighting \
    jq \
    httpie \
    papirus-icon-theme

echo ""
echo "=== 2. Instalando utilidades Cloud Computing (AWS CLI + Kubernetes CLI) ==="
dnf install -y awscli2 || echo "Nota: awscli2 no disponible en repo actual, puedes instalarlo desde AWS."
dnf install -y kubernetes-client || echo "Nota: kubectl no disponible en repo actual."

echo ""
echo "=== 3. Sugerencias opcionales para tu sprint de 2-3 meses ==="
cat <<'EOF'
- Terraform (IaC):
    sudo dnf config-manager addrepo --from-repofile=https://rpm.releases.hashicorp.com/fedora/hashicorp.repo
    sudo dnf install -y terraform
- LazyDocker (TUI para contenedores):
    go install github.com/jesseduffield/lazydocker@latest
- Habilitar Docker sin sudo (si aún no está):
    sudo systemctl enable --now docker
    sudo usermod -aG docker $SUDO_USER
EOF

echo ""
echo "✅ Instalación base completada. Abre una nueva terminal Kitty para activar fzf y sugerencias de Zsh."
