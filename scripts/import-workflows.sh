#!/usr/bin/env bash
# Uvozi sve workflow-e iz ./workflows u n8n (npr. posle kloniranja repoa na novoj mašini).
# Posle uvoza u n8n-u ručno napravi credentials (Postgres, SMTP, Header Auth) i poveži ih u nodovima.
set -euo pipefail
export MSYS_NO_PATHCONV=1 
docker compose exec -T n8n n8n import:workflow --separate --input=/home/node/workflows/
echo "Uvoz završen. Otvori http://localhost:5678 i poveži credentials."
