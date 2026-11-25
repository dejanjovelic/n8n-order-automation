-- Izvršava se automatski pri PRVOM pokretanju Postgres kontejnera.
-- Pravi posebnu bazu za poslovne podatke, odvojenu od interne baze n8n-a.

CREATE DATABASE orders_app;
\connect orders_app

-- Zaglavlje porudžbine (analogno VBAK u SAP SD)
CREATE TABLE orders (
    id              SERIAL PRIMARY KEY,
    external_ref    TEXT        NOT NULL UNIQUE,      -- broj porudžbine partnera; štiti od duplog slanja
    customer_name   TEXT        NOT NULL,
    customer_email  TEXT        NOT NULL,
    currency        CHAR(3)     NOT NULL,
    total_original  NUMERIC(12,2) NOT NULL,
    fx_rate         NUMERIC(14,6) NOT NULL DEFAULT 1, -- kurs valuta -> EUR
    total_eur       NUMERIC(12,2) NOT NULL,
    status          TEXT        NOT NULL
                    CHECK (status IN ('APPROVED', 'PENDING_APPROVAL', 'REJECTED')),
    created_at      TIMESTAMPTZ NOT NULL DEFAULT now(),
    approved_at     TIMESTAMPTZ
);

-- Stavke porudžbine (analogno VBAP)
CREATE TABLE order_items (
    id          SERIAL PRIMARY KEY,
    order_id    INTEGER       NOT NULL REFERENCES orders(id) ON DELETE CASCADE,
    sku         TEXT          NOT NULL,
    description TEXT,
    qty         NUMERIC(12,3) NOT NULL CHECK (qty > 0),
    unit_price  NUMERIC(12,2) NOT NULL CHECK (unit_price >= 0)
);

-- Zahtevi koji nisu prošli validaciju (za analizu i podršku partnerima)
CREATE TABLE rejected_requests (
    id          SERIAL PRIMARY KEY,
    payload     JSONB       NOT NULL,
    errors      JSONB       NOT NULL,
    received_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- Tehničke greške koje upisuje WF3 (Error Handler)
CREATE TABLE error_log (
    id             SERIAL PRIMARY KEY,
    workflow_name  TEXT,
    node_name      TEXT,
    message        TEXT,
    execution_id   TEXT,
    execution_url  TEXT,
    created_at     TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE INDEX idx_orders_created_at ON orders (created_at);
CREATE INDEX idx_orders_status     ON orders (status);

-- Primer upita za WF1: zaglavlje i stavke u JEDNOJ naredbi (atomično – ili se upiše sve, ili ništa).
-- U n8n Postgres nodu (Execute Query) $1..$8 popuniš u "Query Parameters".
--
-- WITH new_order AS (
--   INSERT INTO orders (external_ref, customer_name, customer_email, currency,
--                       total_original, fx_rate, total_eur, status)
--   VALUES ($1, $2, $3, $4, $5, $6, $7, $8)
--   RETURNING id
-- ), new_items AS (
--   INSERT INTO order_items (order_id, sku, description, qty, unit_price)
--   SELECT new_order.id, i.sku, i.description, i.qty, i.unit_price
--   FROM new_order,
--        jsonb_to_recordset($9::jsonb) AS i(sku text, description text, qty numeric, unit_price numeric)
--   RETURNING 1
-- )
-- SELECT id AS order_id FROM new_order;   -- vraća tačno jedan red sa ID-jem nove porudžbine
--
-- Primer upita za WF2 (dnevni izveštaj za juče):
--
-- SELECT count(*)                                         AS broj_porudzbina,
--        coalesce(sum(total_eur), 0)                      AS ukupno_eur,
--        count(*) FILTER (WHERE status = 'PENDING_APPROVAL') AS na_odobrenju
-- FROM orders
-- WHERE created_at >= date_trunc('day', now()) - interval '1 day'
--   AND created_at <  date_trunc('day', now());
