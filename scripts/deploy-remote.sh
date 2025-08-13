#!/usr/bin/env bash
set -euo pipefail

if [ $# -lt 2 ]; then
  echo "Uso: $0 usuario@host ruta_remota" >&2
  exit 1
fi

REMOTE="$1"
REMOTE_DIR="$2"

echo "==> Sincronizando proyecto a $REMOTE:$REMOTE_DIR"
ssh "$REMOTE" "mkdir -p '$REMOTE_DIR'"
rsync -az --delete --exclude ".git" --exclude "node_modules" ./ "$REMOTE":"$REMOTE_DIR"/

echo "==> Pull y arranque en remoto"
ssh "$REMOTE" "cd '$REMOTE_DIR' && docker compose pull && docker compose up -d"

echo "Listo. La API debería estar disponible en el puerto configurado del servidor remoto."


