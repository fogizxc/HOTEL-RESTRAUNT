-- PHASE 10 CRM, LOYALTY, GUEST PORTAL SUPPORT. Consent and points are append-only. customer_profiles was created in phase 04.
\set ON_ERROR_STOP on
ALTER TABLE customer_profiles ADD COLUMN merged_into_id uuid, ADD COLUMN status text NOT NULL DEFAULT 'active' CHECK (status IN ('active','merged','erased')),
  ADD CONSTRAINT customer_merge_fk FOREIGN KEY (tenant_id, merged_into_id) REFERENCES customer_profiles (tenant_id, id), ADD CONSTRAINT customer_no_self_merge CHECK (merged_into_id IS NULL OR merged_into_id <> id);
CREATE TABLE customer_identity_links (
  tenant_id uuid NOT NULL, id uuid NOT NULL DEFAULT gen_random_uuid(), customer_id uuid NOT NULL, identity_type text NOT NULL CHECK (identity_type IN ('phone','email','whatsapp')), identity_hash bytea NOT NULL, verified_at timestamptz,
  PRIMARY KEY (tenant_id, id), UNIQUE (tenant_id, identity_type, identity_hash), FOREIGN KEY (tenant_id, customer_id) REFERENCES customer_profiles (tenant_id, id)
);
CREATE TABLE customer_consents (  -- append-only history; current state = latest row per (customer, purpose)
  tenant_id uuid NOT NULL, id uuid NOT NULL DEFAULT gen_random_uuid(), customer_id uuid NOT NULL, purpose text NOT NULL CHECK (purpose IN ('service','marketing_email','marketing_sms','marketing_whatsapp','loyalty','analytics')),
  granted boolean NOT NULL, notice_version text NOT NULL, channel text NOT NULL, recorded_at timestamptz NOT NULL DEFAULT now(), PRIMARY KEY (tenant_id, id), FOREIGN KEY (tenant_id, customer_id) REFERENCES customer_profiles (tenant_id, id)
);
CREATE TABLE customer_preferences (tenant_id uuid NOT NULL, customer_id uuid NOT NULL, preferences jsonb NOT NULL DEFAULT '{}', updated_at timestamptz NOT NULL DEFAULT now(), PRIMARY KEY (tenant_id, customer_id), FOREIGN KEY (tenant_id, customer_id) REFERENCES customer_profiles (tenant_id, id));
CREATE TABLE loyalty_programs (tenant_id uuid NOT NULL, id uuid NOT NULL DEFAULT gen_random_uuid(), name text NOT NULL, earn_rate_bps int NOT NULL CHECK (earn_rate_bps >= 0), point_value_minor bigint NOT NULL CHECK (point_value_minor > 0), expiry_days int, status text NOT NULL DEFAULT 'active', PRIMARY KEY (tenant_id, id));
CREATE TABLE loyalty_accounts (tenant_id uuid NOT NULL, id uuid NOT NULL DEFAULT gen_random_uuid(), program_id uuid NOT NULL, customer_id uuid NOT NULL, tier text NOT NULL DEFAULT 'base', points_balance bigint NOT NULL DEFAULT 0, PRIMARY KEY (tenant_id, id), UNIQUE (tenant_id, program_id, customer_id),
  CONSTRAINT no_negative_points CHECK (points_balance >= 0), FOREIGN KEY (tenant_id, program_id) REFERENCES loyalty_programs (tenant_id, id), FOREIGN KEY (tenant_id, customer_id) REFERENCES customer_profiles (tenant_id, id));
CREATE TABLE loyalty_ledger_entries (tenant_id uuid NOT NULL, id uuid NOT NULL DEFAULT gen_random_uuid(), account_id uuid NOT NULL, points bigint NOT NULL CHECK (points <> 0), kind text NOT NULL CHECK (kind IN ('earn','redeem','expire','adjust','reverse')),
  source_type text NOT NULL, source_id uuid, idempotency_key text NOT NULL, created_at timestamptz NOT NULL DEFAULT now(), PRIMARY KEY (tenant_id, id), UNIQUE (tenant_id, idempotency_key), FOREIGN KEY (tenant_id, account_id) REFERENCES loyalty_accounts (tenant_id, id));
CREATE OR REPLACE FUNCTION app.apply_points() RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path = public, pg_temp AS $$
BEGIN UPDATE loyalty_accounts SET points_balance = points_balance + NEW.points WHERE tenant_id = NEW.tenant_id AND id = NEW.account_id; RETURN NEW; END $$;
CREATE TRIGGER loyalty_apply AFTER INSERT ON loyalty_ledger_entries FOR EACH ROW EXECUTE FUNCTION app.apply_points();
CREATE TABLE reward_catalogue (tenant_id uuid NOT NULL, id uuid NOT NULL DEFAULT gen_random_uuid(), name text NOT NULL, points_cost bigint NOT NULL CHECK (points_cost > 0), status text NOT NULL DEFAULT 'active', PRIMARY KEY (tenant_id, id));
CREATE TABLE reward_redemptions (tenant_id uuid NOT NULL, id uuid NOT NULL DEFAULT gen_random_uuid(), account_id uuid NOT NULL, reward_id uuid NOT NULL, ledger_entry_id uuid NOT NULL, status text NOT NULL DEFAULT 'issued' CHECK (status IN ('issued','used','void')), created_at timestamptz NOT NULL DEFAULT now(),
  PRIMARY KEY (tenant_id, id), FOREIGN KEY (tenant_id, account_id) REFERENCES loyalty_accounts (tenant_id, id), FOREIGN KEY (tenant_id, reward_id) REFERENCES reward_catalogue (tenant_id, id), FOREIGN KEY (tenant_id, ledger_entry_id) REFERENCES loyalty_ledger_entries (tenant_id, id));
CREATE TABLE membership_plans (tenant_id uuid NOT NULL, id uuid NOT NULL DEFAULT gen_random_uuid(), name text NOT NULL, price_minor bigint NOT NULL CHECK (price_minor >= 0), benefits jsonb NOT NULL DEFAULT '{}', status text NOT NULL DEFAULT 'active', PRIMARY KEY (tenant_id, id));
CREATE TABLE customer_memberships (tenant_id uuid NOT NULL, id uuid NOT NULL DEFAULT gen_random_uuid(), customer_id uuid NOT NULL, plan_id uuid NOT NULL, starts_on date NOT NULL, ends_on date NOT NULL, status text NOT NULL DEFAULT 'active', PRIMARY KEY (tenant_id, id), CHECK (ends_on > starts_on),
  FOREIGN KEY (tenant_id, customer_id) REFERENCES customer_profiles (tenant_id, id), FOREIGN KEY (tenant_id, plan_id) REFERENCES membership_plans (tenant_id, id));
CREATE TABLE segments (tenant_id uuid NOT NULL, id uuid NOT NULL DEFAULT gen_random_uuid(), name text NOT NULL, rule jsonb NOT NULL, PRIMARY KEY (tenant_id, id));
CREATE TABLE campaigns (tenant_id uuid NOT NULL, id uuid NOT NULL DEFAULT gen_random_uuid(), name text NOT NULL, channel text NOT NULL CHECK (channel IN ('email','sms','whatsapp')), segment_id uuid, template_code text NOT NULL, status text NOT NULL DEFAULT 'draft' CHECK (status IN ('draft','scheduled','sending','done','cancelled')),
  scheduled_at timestamptz, PRIMARY KEY (tenant_id, id), FOREIGN KEY (tenant_id, segment_id) REFERENCES segments (tenant_id, id));
CREATE TABLE campaign_deliveries (tenant_id uuid NOT NULL, id uuid NOT NULL DEFAULT gen_random_uuid(), campaign_id uuid NOT NULL, customer_id uuid NOT NULL, status text NOT NULL DEFAULT 'queued', consent_checked_at timestamptz NOT NULL, PRIMARY KEY (tenant_id, id), UNIQUE (tenant_id, campaign_id, customer_id),
  FOREIGN KEY (tenant_id, campaign_id) REFERENCES campaigns (tenant_id, id), FOREIGN KEY (tenant_id, customer_id) REFERENCES customer_profiles (tenant_id, id));
CREATE TABLE feedback_records (tenant_id uuid NOT NULL, id uuid NOT NULL DEFAULT gen_random_uuid(), property_id uuid, customer_id uuid, source_type text NOT NULL, source_id uuid, rating int CHECK (rating BETWEEN 1 AND 5), comment text, created_at timestamptz NOT NULL DEFAULT now(),
  PRIMARY KEY (tenant_id, id), FOREIGN KEY (tenant_id, property_id) REFERENCES properties (tenant_id, id), FOREIGN KEY (tenant_id, customer_id) REFERENCES customer_profiles (tenant_id, id));
CREATE TABLE complaints (tenant_id uuid NOT NULL, id uuid NOT NULL DEFAULT gen_random_uuid(), property_id uuid, customer_id uuid, summary text NOT NULL, status text NOT NULL DEFAULT 'open' CHECK (status IN ('open','investigating','resolved','closed')), assigned_to uuid,
  created_at timestamptz NOT NULL DEFAULT now(), updated_at timestamptz NOT NULL DEFAULT now(), version int NOT NULL DEFAULT 1, PRIMARY KEY (tenant_id, id), FOREIGN KEY (tenant_id, customer_id) REFERENCES customer_profiles (tenant_id, id));
CREATE TABLE data_subject_requests (  -- DPDP: access, correction, erasure, grievance. Deadline-tracked.
  tenant_id uuid NOT NULL, id uuid NOT NULL DEFAULT gen_random_uuid(), customer_id uuid, request_type text NOT NULL CHECK (request_type IN ('access','correction','erasure','grievance','nomination')),
  status text NOT NULL DEFAULT 'received' CHECK (status IN ('received','verified','in_progress','completed','rejected')), received_at timestamptz NOT NULL DEFAULT now(), due_at timestamptz NOT NULL, completed_at timestamptz, handled_by uuid, notes text,
  PRIMARY KEY (tenant_id, id), FOREIGN KEY (tenant_id, customer_id) REFERENCES customer_profiles (tenant_id, id)
);
SELECT app.protect('customer_identity_links'); SELECT app.protect('customer_consents', NULL, true); SELECT app.protect('customer_preferences'); SELECT app.protect('loyalty_programs'); SELECT app.protect('loyalty_accounts');
REVOKE UPDATE ON loyalty_accounts FROM hos_app;  -- points move only via ledger trigger
CREATE POLICY loyalty_trigger_writes ON loyalty_accounts FOR ALL TO hos_owner USING (tenant_id = app.tenant_id()) WITH CHECK (tenant_id = app.tenant_id());
SELECT app.protect('loyalty_ledger_entries', NULL, true); SELECT app.protect('reward_catalogue'); SELECT app.protect('reward_redemptions'); SELECT app.protect('membership_plans'); SELECT app.protect('customer_memberships');
SELECT app.protect('segments'); SELECT app.protect('campaigns'); SELECT app.protect('campaign_deliveries'); SELECT app.protect('feedback_records','property_id'); SELECT app.protect('complaints'); SELECT app.protect('data_subject_requests');
SELECT app.versioned('complaints');
