#!/usr/bin/env bash
# Izvozi sve workflow-e iz n8n-a u ./workflows (jedan JSON fajl po workflow-u), spremno za commit.
# Credentials se NE izvoze – u JSON-u ostaje samo ime/ID credential-a, ne i lozinka.
set -euo pipefail
docker compose exec -T n8n n8n export:workflow --all --separate --pretty --output=/home/node/workflows/
echo "Izvezeno u ./workflows:"
ls -1 workflows/*.json
