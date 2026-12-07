#!/usr/bin/env bash
# Izvozi workflow-e projekta iz n8n-a u ./workflows, svaki u fajl sa stalnim imenom.
# ID workflow-a vidiš u URL-u kad ga otvoriš: http://localhost:5678/workflow/<ID>
# Credentials se NE izvoze – u JSON-u ostaje samo ime/ID credential-a, ne i lozinka.
set -euo pipefail
export MSYS_NO_PATHCONV=1

# ime fajla = ID workflow-a u n8n-u
declare -A WORKFLOWS=(
  [wf1-order-intake]="D93uSyhBDAzZqbvZ"
  [wf2-Daily-Report]="tSaNoJ7iVarkoMBb"
  [wf3-error-handler]="bH3emGwa61ZLCM4h"
  [Day2-FX-Rate]="qSx7c4NdRG3vVCFs"
  [Day3-Data-Expressions]="dUEeQNp5xEzDq5cC"
 
)

for name in "${!WORKFLOWS[@]}"; do
  id="${WORKFLOWS[$name]}"
  docker compose exec -T n8n n8n export:workflow --id="$id" --separate --pretty --output=/home/node/workflows/
  mv "workflows/${id}.json" "workflows/${name}.json"
  echo "Izvezeno: workflows/${name}.json"
done