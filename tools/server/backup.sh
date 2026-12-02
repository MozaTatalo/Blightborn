#!/usr/bin/env bash
# Cópia de segurança das contas: um arquivo por dia, guarda os últimos 14.
set -euo pipefail

DATA="/var/lib/blightborn/.local/share/godot/app_userdata/Blightborn/server"
DEST="/var/backups/blightborn"

[ -d "$DATA" ] || exit 0
tar -czf "$DEST/contas-$(date +%F).tar.gz" -C "$DATA" .
ls -1t "$DEST"/contas-*.tar.gz | tail -n +15 | xargs -r rm --
