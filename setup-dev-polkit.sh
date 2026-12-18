#!/usr/bin/env bash
# =============================================================================
# setup-dev-polkit.sh — Regla Polkit local para iniciar/detener BDs y Docker
# sin pedir contraseña cada vez desde Dev Hub (Rofi) o Waybar.
#
# Alcance estricto:
#   - Solo usuarios del grupo 'wheel' en sesión local activa.
#   - Solo acciones start / stop / restart.
#   - Solo servicios de BD locales (MySQL, MariaDB, PostgreSQL, Redis/Valkey,
#     MongoDB) y Docker.
#
# Uso:
#   sudo bash ~/dotfiles/setup-dev-polkit.sh
#   sudo bash ~/dotfiles/setup-dev-polkit.sh --uninstall
# =============================================================================
set -euo pipefail

RULE_PATH="/etc/polkit-1/rules.d/50-dev-services.rules"

if [ "$EUID" -ne 0 ]; then
    echo "Ejecuta con sudo: sudo bash $0 ${1:-}"
    exit 1
fi

if [ "${1:-}" = "--uninstall" ]; then
    if [ -f "$RULE_PATH" ]; then
        rm -f "$RULE_PATH"
        echo "✅ Regla eliminada: $RULE_PATH"
    else
        echo "ℹ️  No existía la regla: $RULE_PATH"
    fi
    exit 0
fi

install -d -m 0755 /etc/polkit-1/rules.d

cat <<'EOF' > "$RULE_PATH"
// Gestionado por ~/dotfiles/setup-dev-polkit.sh
// Permite a usuarios del grupo wheel en sesión local activa iniciar/detener/reiniciar
// servicios locales de bases de datos y Docker sin pedir contraseña cada vez.
polkit.addRule(function(action, subject) {
    if (action.id !== "org.freedesktop.systemd1.manage-units") {
        return;
    }
    if (!subject.local || !subject.active || !subject.isInGroup("wheel")) {
        return;
    }

    var verb = action.lookup("verb");
    if (verb !== "start" && verb !== "stop" && verb !== "restart") {
        return;
    }

    var unit = action.lookup("unit");
    var allowed = [
        "mysqld.service",
        "mysql.service",
        "mariadb.service",
        "postgresql.service",
        "redis.service",
        "valkey.service",
        "mongod.service",
        "docker.service",
        "docker.socket"
    ];

    if (allowed.indexOf(unit) !== -1 || /^postgresql-\d+\.service$/.test(unit)) {
        return polkit.Result.YES;
    }
});
EOF

chmod 0644 "$RULE_PATH"
chown root:root "$RULE_PATH"

echo "✅ Regla Polkit instalada en: $RULE_PATH"
echo "   Polkit recarga las reglas automáticamente."
echo "   Ahora Dev Hub (SUPER + ALT + SHIFT + D) y Waybar iniciarán/detendrán tus BDs al instante."
echo "   Para revertir: sudo bash $0 --uninstall"
