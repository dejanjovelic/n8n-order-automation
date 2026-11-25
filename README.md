# Order Intake Automation (n8n)

> Kostur README-a. Popunjavaš ga 5.12. – sekcije označene sa TODO.

Automatizovan prijem porudžbina za malu distributersku firmu: n8n prima porudžbinu preko webhook-a,
validira je, preračunava valutu u EUR (Frankfurter API), upisuje je u PostgreSQL, primenjuje pravilo
odobrenja i šalje mejl. Jednom dnevno stiže izveštaj, a svaka greška se loguje i prijavljuje.

## Problem
TODO: 3–4 rečenice – ručno prepisivanje porudžbina, greške, kašnjenje odobrenja velikih porudžbina.

## Arhitektura
TODO: dijagram (Mermaid) + screenshot svakog workflow-a.

| Workflow | Trigger | Šta radi |
| --- | --- | --- |
| WF1 Order Intake | Webhook `POST /webhook/orders` | validacija → kurs → upis → pravilo odobrenja → mejl → odgovor 201/400/409 |
| WF2 Daily Report | Schedule, 08:00 | zbir za prethodni dan → HTML mejl |
| WF3 Error Handler | Error Trigger | upis u `error_log` + alert mejl |

## Pokretanje
```bash
cp .env.example .env          # pa promeni lozinke i ključ
docker compose up -d
./scripts/import-workflows.sh
```
- n8n: http://localhost:5678
- Mailpit (test mejlovi): http://localhost:8025
- PostgreSQL: localhost:5432, baza `orders_app`

Posle uvoza napravi credentials u n8n-u: Postgres (host `postgres`, baza `orders_app`),
SMTP (host `mailpit`, port `1025`, bez SSL-a), Header Auth (`X-API-Key`).

## Testiranje
```bash
./test/send-orders.sh
```
Ili otvori `test/orders.http` u VS Code (REST Client) – 5 slučajeva: OK, veliki iznos, nevalidno, duplikat, bez ključa.

## API
| Status | Kada |
| --- | --- |
| 201 | porudžbina primljena |
| 400 | validacija nije prošla |
| 401/403 | nema ili je pogrešan `X-API-Key` |
| 409 | `external_ref` već postoji |
| 500 | neočekivana greška (logovana u `error_log`) |

## Odluke i ograničenja
TODO: npr. zašto posebna baza `orders_app`, zašto jedna SQL naredba za zaglavlje + stavke,
šta bi se promenilo u produkciji (HTTPS, queue mode, pravi SMTP, tajne u secret manager-u).

## Demo
TODO: GIF ili video do 2 min.
