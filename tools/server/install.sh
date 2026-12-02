#!/usr/bin/env bash
# Prepara um VPS (Ubuntu ou Debian) para rodar o servidor do Blightborn.
# Rode uma vez, como root, na pasta onde estão este script, o
# blightborn.service, o backup.sh e o blightborn-server.x86_64:
#
#   sudo bash install.sh
#
# Para publicar uma versão nova depois, rode de novo: ele troca o
# executável e reinicia o serviço. As contas não são tocadas.
set -euo pipefail

HERE="$(cd "$(dirname "$0")" && pwd)"
PORT=24565

if ! id blightborn >/dev/null 2>&1; then
	useradd --system --home-dir /var/lib/blightborn --create-home --shell /usr/sbin/nologin blightborn
fi
mkdir -p /opt/blightborn /var/lib/blightborn /var/backups/blightborn
# O segredo do aplicativo do Discord fica aqui, fora do executável e do repositório.
mkdir -p /etc/blightborn
if [ ! -f /etc/blightborn/discord.env ]; then
	echo "# BLIGHTBORN_DISCORD_SECRET=cole_aqui_o_client_secret" > /etc/blightborn/discord.env
fi
chown root:blightborn /etc/blightborn/discord.env
chmod 640 /etc/blightborn/discord.env
chown -R blightborn:blightborn /var/lib/blightborn /var/backups/blightborn

install -m 755 "$HERE/blightborn-server.x86_64" /opt/blightborn/blightborn-server.x86_64.new
mv /opt/blightborn/blightborn-server.x86_64.new /opt/blightborn/blightborn-server.x86_64
install -m 755 "$HERE/backup.sh" /opt/blightborn/backup.sh
install -m 644 "$HERE/blightborn.service" /etc/systemd/system/blightborn.service

# Cópia de segurança das contas, toda madrugada.
echo "17 4 * * * blightborn /opt/blightborn/backup.sh" > /etc/cron.d/blightborn-backup

# O jogo usa uma porta UDP só.
if command -v ufw >/dev/null 2>&1; then
	ufw allow "$PORT/udp" || true
fi

systemctl daemon-reload
systemctl enable blightborn
systemctl restart blightborn
sleep 2
systemctl --no-pager --lines=5 status blightborn || true
echo
echo "Pronto. Os jogadores entram com:  Blightborn.exe -- --connect=ENDERECO_DO_VPS"
echo "Login do Discord: ponha o Client Secret em /etc/blightborn/discord.env e rode systemctl restart blightborn."
echo "Registros:  journalctl -u blightborn -f"
