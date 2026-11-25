#!/usr/bin/env bash
# Šalje validnu test porudžbinu na WF1 i ispisuje HTTP status i odgovor.
# Upotreba:  ./test/send-orders.sh            (test URL, dok je workflow otvoren u editoru)
#            BASE=http://localhost:5678/webhook ./test/send-orders.sh   (aktivan workflow)
set -euo pipefail

BASE="${BASE:-http://localhost:5678/webhook-test}"
API_KEY="${ORDERS_API_KEY:-dev-key-123}"
REF="PO-$(date +%Y%m%d-%H%M%S)"   # svaki put nov broj, da ne dobiješ 409

curl -sS -w '\nHTTP %{http_code}\n' -X POST "$BASE/orders" \
  -H 'Content-Type: application/json' \
  -H "X-API-Key: $API_KEY" \
  -d @- <<JSON
{
  "external_ref": "$REF",
  "customer": { "name": "Alfa Trade d.o.o.", "email": "nabavka@alfatrade.example" },
  "currency": "USD",
  "items": [
    { "sku": "PAL-120", "description": "Euro paleta 120x80", "qty": 40, "unit_price": 12.5 },
    { "sku": "FOL-500", "description": "Stretch folija 500 mm", "qty": 10, "unit_price": 18.9 }
  ]
}
JSON
