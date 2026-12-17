#!/usr/bin/env bash
set -euo pipefail

if [ "$EUID" -ne 0 ]; then
    echo "Ejecuta con sudo: sudo $0"
    exit 1
fi

echo "=== 1. Optimizando memoria ZRAM (sysctl) ==="
cat > /etc/sysctl.d/99-zram.conf <<'EOF'
vm.swappiness = 150
vm.page-cluster = 0
vm.watermark_boost_factor = 0
vm.watermark_scale_factor = 125
EOF
sysctl --system >/dev/null

echo "=== 2. Aplicando parámetros Intel HD 620 en GRUB ==="
grubby --update-kernel=ALL --args="i915.enable_fbc=1 i915.enable_psr=0"

echo "=== 3. Instalando utilidades ligeras (OCR, Swappy, QR, Polkit) ==="
dnf install -y tesseract tesseract-langpack-spa swappy zbar mate-polkit

echo "=== Verificación ==="
sysctl vm.swappiness vm.page-cluster
grubby --info=DEFAULT | grep '^args='
echo "=== Todo aplicado correctamente ==="
