-- migrate:up

-- 1. Ampliar ENUM payment_method con MERCADO_PAGO
ALTER TYPE payment_method ADD VALUE IF NOT EXISTS 'MERCADO_PAGO';

-- 2. Configuración multi-país por pasarela + Mercado Pago en payment_gateway_settings
ALTER TABLE payment_gateway_settings
    ADD COLUMN IF NOT EXISTS pago_movil_countries VARCHAR(255) NOT NULL DEFAULT 'VE',
    ADD COLUMN IF NOT EXISTS vexpay_countries VARCHAR(255) NOT NULL DEFAULT 'VE',
    ADD COLUMN IF NOT EXISTS zelle_countries VARCHAR(255) NOT NULL DEFAULT 'VE',
    ADD COLUMN IF NOT EXISTS binance_countries VARCHAR(255) NOT NULL DEFAULT 'ALL',
    ADD COLUMN IF NOT EXISTS mercado_pago_enabled BOOLEAN NOT NULL DEFAULT TRUE,
    ADD COLUMN IF NOT EXISTS mercado_pago_countries VARCHAR(255) NOT NULL DEFAULT 'CL';

UPDATE payment_gateway_settings
SET pago_movil_countries = COALESCE(NULLIF(TRIM(pago_movil_countries), ''), 'VE'),
    vexpay_countries = COALESCE(NULLIF(TRIM(vexpay_countries), ''), 'VE'),
    zelle_countries = COALESCE(NULLIF(TRIM(zelle_countries), ''), 'VE'),
    binance_countries = COALESCE(NULLIF(TRIM(binance_countries), ''), 'ALL'),
    mercado_pago_enabled = COALESCE(mercado_pago_enabled, TRUE),
    mercado_pago_countries = COALESCE(NULLIF(TRIM(mercado_pago_countries), ''), 'CL');

-- 3. Disponibilidad y precios por país para planes de suscripción
CREATE TABLE IF NOT EXISTS subscription_plan_countries (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v7(),
    plan_id VARCHAR(50) NOT NULL REFERENCES subscription_plans(id) ON DELETE CASCADE,
    country_code VARCHAR(10) NOT NULL,
    currency_code VARCHAR(10) NOT NULL DEFAULT 'USD',
    local_price NUMERIC(14,2),
    is_active BOOLEAN NOT NULL DEFAULT TRUE,
    created_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT uq_subscription_plan_country UNIQUE (plan_id, country_code),
    CONSTRAINT chk_plan_country_local_price_non_negative CHECK (local_price IS NULL OR local_price >= 0)
);

CREATE INDEX IF NOT EXISTS idx_plan_countries_lookup
    ON subscription_plan_countries(country_code, is_active);

-- Seed inicial: asignar todos los planes existentes EXCLUSIVAMENTE a Venezuela (VE) en USD.
-- Chile (CL) NO se activa automáticamente; el admin lo habilitará y definirá su precio en el panel.
INSERT INTO subscription_plan_countries (plan_id, country_code, currency_code, local_price, is_active)
SELECT id, 'VE', 'USD', price_usd, TRUE
FROM subscription_plans
ON CONFLICT (plan_id, country_code) DO NOTHING;

-- 4. Trazabilidad de suscripciones recurrentes externas en athlete_subscriptions
ALTER TABLE athlete_subscriptions
    ADD COLUMN IF NOT EXISTS provider VARCHAR(50),
    ADD COLUMN IF NOT EXISTS external_subscription_id VARCHAR(120),
    ADD COLUMN IF NOT EXISTS external_status VARCHAR(50),
    ADD COLUMN IF NOT EXISTS auto_renew BOOLEAN NOT NULL DEFAULT FALSE,
    ADD COLUMN IF NOT EXISTS cancelled_at TIMESTAMP WITH TIME ZONE;

CREATE INDEX IF NOT EXISTS idx_athlete_subs_external_id
    ON athlete_subscriptions(external_subscription_id)
    WHERE external_subscription_id IS NOT NULL;

-- 5. Trazabilidad multimoneda y Mercado Pago en payment_transactions
ALTER TABLE payment_transactions
    ADD COLUMN IF NOT EXISTS country_code VARCHAR(10),
    ADD COLUMN IF NOT EXISTS currency_code VARCHAR(10) NOT NULL DEFAULT 'USD',
    ADD COLUMN IF NOT EXISTS amount_clp INTEGER,
    ADD COLUMN IF NOT EXISTS clp_exchange_rate NUMERIC(12,4),
    ADD COLUMN IF NOT EXISTS mp_preapproval_id VARCHAR(120),
    ADD COLUMN IF NOT EXISTS mp_authorized_payment_id VARCHAR(120),
    ADD COLUMN IF NOT EXISTS mp_payment_id VARCHAR(120);

CREATE INDEX IF NOT EXISTS idx_payment_tx_mp_preapproval
    ON payment_transactions(mp_preapproval_id)
    WHERE mp_preapproval_id IS NOT NULL;

CREATE UNIQUE INDEX IF NOT EXISTS uq_payment_tx_mp_authorized_payment
    ON payment_transactions(mp_authorized_payment_id)
    WHERE mp_authorized_payment_id IS NOT NULL;

CREATE UNIQUE INDEX IF NOT EXISTS uq_payment_tx_mp_payment
    ON payment_transactions(mp_payment_id)
    WHERE mp_payment_id IS NOT NULL;

-- 6. Tabla de auditoría e idempotencia para webhooks de Mercado Pago
CREATE TABLE IF NOT EXISTS mercado_pago_webhook_events (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v7(),
    event_key VARCHAR(180) UNIQUE NOT NULL,
    event_type VARCHAR(80) NOT NULL,
    resource_id VARCHAR(120),
    livemode BOOLEAN NOT NULL DEFAULT FALSE,
    payload TEXT NOT NULL,
    processed_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT CURRENT_TIMESTAMP
);

-- migrate:down

DROP TABLE IF EXISTS mercado_pago_webhook_events;

DROP INDEX IF EXISTS uq_payment_tx_mp_payment;
DROP INDEX IF EXISTS uq_payment_tx_mp_authorized_payment;
DROP INDEX IF EXISTS idx_payment_tx_mp_preapproval;

ALTER TABLE payment_transactions
    DROP COLUMN IF EXISTS mp_payment_id,
    DROP COLUMN IF EXISTS mp_authorized_payment_id,
    DROP COLUMN IF EXISTS mp_preapproval_id,
    DROP COLUMN IF EXISTS clp_exchange_rate,
    DROP COLUMN IF EXISTS amount_clp,
    DROP COLUMN IF EXISTS currency_code,
    DROP COLUMN IF EXISTS country_code;

DROP INDEX IF EXISTS idx_athlete_subs_external_id;

ALTER TABLE athlete_subscriptions
    DROP COLUMN IF EXISTS cancelled_at,
    DROP COLUMN IF EXISTS auto_renew,
    DROP COLUMN IF EXISTS external_status,
    DROP COLUMN IF EXISTS external_subscription_id,
    DROP COLUMN IF EXISTS provider;

DROP INDEX IF EXISTS idx_plan_countries_lookup;
DROP TABLE IF EXISTS subscription_plan_countries;

ALTER TABLE payment_gateway_settings
    DROP COLUMN IF EXISTS mercado_pago_countries,
    DROP COLUMN IF EXISTS mercado_pago_enabled,
    DROP COLUMN IF EXISTS binance_countries,
    DROP COLUMN IF EXISTS zelle_countries,
    DROP COLUMN IF EXISTS vexpay_countries,
    DROP COLUMN IF EXISTS pago_movil_countries;
