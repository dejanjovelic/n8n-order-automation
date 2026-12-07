# Order Intake Automation (n8n)

Automatizovan prijem porudžbina za malu distributersku firmu: n8n prima porudžbinu preko webhook-a,
validira je, preračunava valutu u EUR (Frankfurter API), upisuje je u PostgreSQL, primenjuje pravilo
odobrenja i šalje mejl. Jednom dnevno stiže izveštaj, a svaka greška se loguje i prijavljuje.

**Tehnologije:** n8n, PostgreSQL, Docker Compose, Mailpit, GitHub Actions

## Problem
U maloj distributerskoj firmi porudžbine iz sistema partnera (web shop, ERP) zaposleni često ručno
prepisuju u svoj sistem. To oduzima vreme i dovodi do grešaka: pogrešnih količina i cena, ili iste
porudžbine unete dva puta.
Iznose u stranoj valuti neko mora ručno da preračuna u EUR, a velike porudžbine čekaju dok menadžer
ne primeti da treba da ih odobri. Uz to, niko nema brz pregled koliko je porudžbina stiglo prethodnog
dana i koliko ih još čeka odobrenje.

## Arhitektura

```mermaid
flowchart TD
    A["Sistem partnera"] -->|"POST /webhook/orders"| B["WF1: Webhook + API ključ"]
    B --> C{"Podaci ispravni?"}
    C -->|"ne"| D["Upis u rejected_requests, odgovor 400"]
    C -->|"da"| E{"Porudžbina već postoji?"}
    E -->|"da"| F["Upis u rejected_requests, odgovor 409"]
    E -->|"ne"| G["Preračun u EUR i upis u bazu"]
    G --> H{"Iznos preko 5.000 EUR?"}
    H -->|"ne"| I["APPROVED, odgovor 201"]
    H -->|"da"| J["PENDING_APPROVAL, odgovor 202"]
    J --> K["Mejl menadžeru sa dugmadima za odluku"]
    K --> L{"Odobreno?"}
    L -->|"da"| M["Mejl kupcu: prihvaćena"]
    L -->|"ne"| N["REJECTED, mejl kupcu: odbijena"]
    I --> M
```

| Workflow | Trigger | Šta radi |
| --- | --- | --- |
| WF1 Order Intake | Webhook `POST /webhook/orders` | validacija → kurs → upis → pravilo odobrenja → odgovor 201/202/400/409 → mejl |
| WF2 Daily Report | Schedule, 08:00 | zbir za prethodni dan → HTML mejl |
| WF3 Error Handler | Error Trigger | upis u `error_log` + alert mejl |

### WF1 Order Intake
![WF1 Order Intake](docs/images/wf1.png)

### WF2 Daily Report
![WF2 Daily Report](docs/images/wf2.png)

Primer izveštaja:

![Dnevni izveštaj](docs/images/report.png)

### WF3 Error Handler
![WF3 Error Handler](docs/images/wf3.png)

## Pokretanje
Potrebni su Docker i Bash (na Windows-u Git Bash).

1. Napravi `.env` i u njemu promeni lozinke i ključ:
   ```bash
   cp .env.example .env
   ```
2. Pokreni servise:
   ```bash
   docker compose up -d
   ```
3. Otvori http://localhost:5678 i napravi nalog u n8n-u.
4. Uvezi workflow-e:
   ```bash
   bash scripts/import-workflows.sh
   ```
5. U n8n-u napravi credentials i izaberi ih u nodovima:
   - **Postgres:** host `postgres`, baza `orders_app`, korisnik i lozinka iz `.env`
   - **SMTP:** host `mailpit`, port `1025`, bez SSL-a
   - **Header Auth:** ime `X-API-Key`, vrednost je API ključ po izboru
6. Objavi workflow-e (Publish).

Test mejlovi se vide u Mailpit-u, na http://localhost:8025.

## Testiranje
```bash
ORDERS_API_KEY="tvoj-kljuc" bash test/send-orders.sh
```
Očekivan odgovor je `HTTP 201` sa brojem porudžbine.

## API
| Status | Kada |
| --- | --- |
| 201 | porudžbina primljena i odobrena |
| 202 | porudžbina primljena, čeka odobrenje (preko 5.000 EUR) |
| 400 | validacija nije prošla |
| 401/403 | nema ili je pogrešan `X-API-Key` |
| 409 | `external_ref` već postoji |
| 500 | neočekivana greška (logovana u `error_log`) |

## Odluke i ograničenja

**Odluke**
- **Posebna baza `orders_app`:** poslovni podaci su odvojeni od interne baze n8n-a.
- **Jedna SQL naredba za zaglavlje i stavke:** upiše se cela porudžbina ili ništa, pa ne može da ostane
  porudžbina bez stavki.
- **Jedinstven `external_ref`:** ista porudžbina ne može da se upiše dva puta, čak ni ako je partner ponovo pošalje.
- **Odobrenje iz mejla:** menadžer odobrava ili odbija porudžbinu klikom, a partner ne čeka jer odmah dobija 202.
- **Poseban workflow za greške:** svi workflow-i koriste isti WF3, pa se greške beleže na jednom mestu.

**Ograničenja**
- Projekat prima porudžbine samo kao JSON preko webhook-a. Sledeći korak bio bi poseban workflow koji
  čita porudžbine iz mejla, izvlači podatke i šalje ih na isti webhook.
- Porudžbina čeka odluku menadžera bez vremenskog ograničenja; podsetnik još ne postoji.
- Baza `orders_app` zamenjuje ERP. U firmi koja koristi ERP, WF1 bi umesto upisa u bazu pozivao njegov API.
- Projekat je namenjen lokalnom pokretanju. Za produkciju bi trebalo dodati HTTPS, pravi SMTP server,
  čuvanje tajni u secret manager-u i n8n queue mode za veći broj porudžbina.
