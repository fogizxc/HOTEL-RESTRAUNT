-- PHASE 02 PLATFORM, SUBSCRIPTIONS, ENTITLEMENTS, NOTIFICATIONS, SUPPORT. Run as hos_owner after 01.
\set ON_ERROR_STOP on
-- Global catalogue (platform-owned; runtime read-only, hos_platform writes)
CREATE TABLE plans (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(), code text NOT NULL, version int NOT NULL DEFAULT 1, name text NOT NULL,
  price_minor bigint NOT NULL CHECK (price_minor >= 0), currency char(3) NOT NULL DEFAULT 'INR', billing_period text NOT NULL CHECK (billing_period IN ('monthly','annual')),
  status text NOT NULL DEFAULT 'draft' CHECK (status IN ('draft','published','retired')), created_at timestamptz NOT NULL DEFAULT now(), UNIQUE (code, version)
);
CREATE TABLE plan_entitlements (
  plan_id uuid NOT NULL REFERENCES plans(id), feature_code text NOT NULL, enabled boolean NOT NULL DEFAULT true, limit_value bigint CHECK (limit_value >= 0), PRIMARY KEY (plan_id, feature_code)
);
CREATE TABLE announcements (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(), title text NOT NULL, body text NOT NULL, audience text NOT NULL DEFAULT 'all', published_at timestamptz, created_by uuid REFERENCES users(id)
);
REVOKE ALL ON plans, plan_entitlements, announcements FROM PUBLIC;
GRANT SELECT ON plans, plan_entitlements, announcements TO hos_app;
GRANT SELECT, INSERT, UPDATE ON plans, plan_entitlements, announcements TO hos_platform;

CREATE TABLE subscriptions (
  tenant_id uuid NOT NULL REFERENCES tenants(id), id uuid NOT NULL DEFAULT gen_random_uuid(), plan_id uuid NOT NULL REFERENCES plans(id),
  status text NOT NULL CHECK (status IN ('trialing','active','past_due','grace','cancelled')), current_period_start date NOT NULL, current_period_end date NOT NULL,
  grace_until date, cancel_at_period_end boolean NOT NULL DEFAULT false, created_at timestamptz NOT NULL DEFAULT now(), updated_at timestamptz NOT NULL DEFAULT now(), version int NOT NULL DEFAULT 1,
  PRIMARY KEY (tenant_id, id), CHECK (current_period_end > current_period_start)
);
CREATE UNIQUE INDEX one_live_subscription ON subscriptions (tenant_id) WHERE status IN ('trialing','active','past_due','grace');
CREATE TABLE platform_entitlement_overrides (
  tenant_id uuid NOT NULL REFERENCES tenants(id), feature_code text NOT NULL, effect text NOT NULL CHECK (effect IN ('allow','deny','limit')), limit_value bigint CHECK (limit_value >= 0),
  reason text NOT NULL, set_by uuid NOT NULL REFERENCES users(id), approved_by uuid REFERENCES users(id), expires_at timestamptz, created_at timestamptz NOT NULL DEFAULT now(),
  PRIMARY KEY (tenant_id, feature_code), CHECK (approved_by IS NULL OR approved_by <> set_by)
);
CREATE TABLE tenant_feature_settings (
  tenant_id uuid NOT NULL REFERENCES tenants(id), feature_code text NOT NULL, enabled boolean NOT NULL, config jsonb NOT NULL DEFAULT '{}', updated_at timestamptz NOT NULL DEFAULT now(), PRIMARY KEY (tenant_id, feature_code)
);
CREATE TABLE usage_counters (
  tenant_id uuid NOT NULL REFERENCES tenants(id), feature_code text NOT NULL, period_start date NOT NULL, used bigint NOT NULL DEFAULT 0 CHECK (used >= 0), PRIMARY KEY (tenant_id, feature_code, period_start)
);
-- SaaS subscription invoices are separate from guest invoices (phase 03). Immutable once issued.
CREATE TABLE subscription_invoices (
  tenant_id uuid NOT NULL REFERENCES tenants(id), id uuid NOT NULL DEFAULT gen_random_uuid(), subscription_id uuid NOT NULL, number text NOT NULL,
  amount_minor bigint NOT NULL CHECK (amount_minor >= 0), tax_minor bigint NOT NULL CHECK (tax_minor >= 0), currency char(3) NOT NULL, issued_at timestamptz NOT NULL DEFAULT now(),
  period_start date NOT NULL, period_end date NOT NULL, PRIMARY KEY (tenant_id, id), UNIQUE (number), FOREIGN KEY (tenant_id, subscription_id) REFERENCES subscriptions (tenant_id, id)
);
CREATE TABLE subscription_payment_attempts (
  tenant_id uuid NOT NULL, id uuid NOT NULL DEFAULT gen_random_uuid(), invoice_id uuid NOT NULL, provider text NOT NULL, provider_payment_id text,
  status text NOT NULL CHECK (status IN ('pending','paid','failed')), attempted_at timestamptz NOT NULL DEFAULT now(), PRIMARY KEY (tenant_id, id),
  FOREIGN KEY (tenant_id, invoice_id) REFERENCES subscription_invoices (tenant_id, id)
);
CREATE TABLE notification_messages (
  tenant_id uuid NOT NULL REFERENCES tenants(id), id uuid NOT NULL DEFAULT gen_random_uuid(), recipient_user_id uuid, recipient_customer_id uuid,
  channel text NOT NULL CHECK (channel IN ('in_app','email','sms','whatsapp')), template_code text NOT NULL, status text NOT NULL DEFAULT 'queued' CHECK (status IN ('queued','sent','failed','read')),
  params jsonb NOT NULL DEFAULT '{}', idempotency_key text, created_at timestamptz NOT NULL DEFAULT now(), sent_at timestamptz, PRIMARY KEY (tenant_id, id), UNIQUE (tenant_id, idempotency_key)
);
CREATE TABLE support_tickets (
  tenant_id uuid NOT NULL REFERENCES tenants(id), id uuid NOT NULL DEFAULT gen_random_uuid(), subject text NOT NULL, status text NOT NULL DEFAULT 'open' CHECK (status IN ('open','pending','resolved','closed')),
  priority text NOT NULL DEFAULT 'normal', opened_by uuid NOT NULL REFERENCES users(id), created_at timestamptz NOT NULL DEFAULT now(), updated_at timestamptz NOT NULL DEFAULT now(), version int NOT NULL DEFAULT 1, PRIMARY KEY (tenant_id, id)
);
CREATE TABLE support_messages (
  tenant_id uuid NOT NULL, id uuid NOT NULL DEFAULT gen_random_uuid(), ticket_id uuid NOT NULL, author_user_id uuid NOT NULL REFERENCES users(id), body text NOT NULL, internal boolean NOT NULL DEFAULT false,
  created_at timestamptz NOT NULL DEFAULT now(), PRIMARY KEY (tenant_id, id), FOREIGN KEY (tenant_id, ticket_id) REFERENCES support_tickets (tenant_id, id)
);
SELECT app.protect('subscriptions'); SELECT app.protect('platform_entitlement_overrides'); SELECT app.protect('tenant_feature_settings'); SELECT app.protect('usage_counters');
SELECT app.protect('subscription_invoices', NULL, true); SELECT app.protect('subscription_payment_attempts'); SELECT app.protect('notification_messages');
SELECT app.protect('support_tickets'); SELECT app.protect('support_messages');
SELECT app.versioned('subscriptions'); SELECT app.versioned('support_tickets');
