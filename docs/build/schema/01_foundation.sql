-- PHASE 01 FOUNDATION: tenancy, identity, RBAC, audit, idempotency, outbox, files.
-- Run as hos_owner. Idempotent where cheap; otherwise forward-only.
\set ON_ERROR_STOP on
CREATE EXTENSION IF NOT EXISTS btree_gist;
CREATE EXTENSION IF NOT EXISTS pgcrypto;
CREATE SCHEMA IF NOT EXISTS app;
REVOKE ALL ON SCHEMA public FROM PUBLIC;
GRANT USAGE ON SCHEMA public, app TO hos_app, hos_platform;

-- ---------- tenant context (set per transaction by the API: SELECT set_config('app.tenant_id', $1, true)) ----------
CREATE OR REPLACE FUNCTION app.tenant_id() RETURNS uuid LANGUAGE sql STABLE AS
$$ SELECT nullif(current_setting('app.tenant_id', true), '')::uuid $$;
-- NULL = all properties of the tenant. Otherwise comma-separated uuids from the validated membership.
CREATE OR REPLACE FUNCTION app.property_scope() RETURNS uuid[] LANGUAGE sql STABLE AS
$$ SELECT CASE WHEN nullif(current_setting('app.property_ids', true), '') IS NULL THEN NULL
               ELSE string_to_array(current_setting('app.property_ids', true), ',')::uuid[] END $$;

CREATE OR REPLACE FUNCTION app.deny_mutation() RETURNS trigger LANGUAGE plpgsql AS
$$ BEGIN RAISE EXCEPTION 'table % is append-only (% blocked)', TG_TABLE_NAME, TG_OP USING ERRCODE='42501'; END $$;

CREATE OR REPLACE FUNCTION app.bump_version() RETURNS trigger LANGUAGE plpgsql AS
$$ BEGIN NEW.version := OLD.version + 1; NEW.updated_at := now(); RETURN NEW; END $$;

-- protect(table, property_column, append_only): forced RLS + tenant (+property) policy + least-privilege grants.
CREATE OR REPLACE FUNCTION app.protect(p_table regclass, p_prop_col text DEFAULT NULL, p_append_only boolean DEFAULT false)
RETURNS void LANGUAGE plpgsql AS $$
DECLARE cond text := 'tenant_id = app.tenant_id()'; t text := p_table::text; tn text := split_part(p_table::text,'.',-1);
BEGIN
  IF p_prop_col IS NOT NULL THEN
    cond := cond || format(' AND (app.property_scope() IS NULL OR %1$I IS NULL OR %1$I = ANY(app.property_scope()))', p_prop_col);
  END IF;
  EXECUTE format('ALTER TABLE %s ENABLE ROW LEVEL SECURITY', t);
  EXECUTE format('ALTER TABLE %s FORCE ROW LEVEL SECURITY', t);
  EXECUTE format('DROP POLICY IF EXISTS tenant_isolation ON %s', t);
  EXECUTE format('CREATE POLICY tenant_isolation ON %s FOR ALL TO hos_app USING (%s) WITH CHECK (%s)', t, cond, cond);
  EXECUTE format('REVOKE ALL ON %s FROM PUBLIC, hos_app, hos_platform', t);
  IF p_append_only THEN
    EXECUTE format('GRANT SELECT, INSERT ON %s TO hos_app', t);
    EXECUTE format('DROP TRIGGER IF EXISTS %I ON %s', tn||'_no_mut', t);
    EXECUTE format('CREATE TRIGGER %I BEFORE UPDATE OR DELETE ON %s FOR EACH ROW EXECUTE FUNCTION app.deny_mutation()', tn||'_no_mut', t);
    EXECUTE format('DROP TRIGGER IF EXISTS %I ON %s', tn||'_no_trunc', t);
    EXECUTE format('CREATE TRIGGER %I BEFORE TRUNCATE ON %s FOR EACH STATEMENT EXECUTE FUNCTION app.deny_mutation()', tn||'_no_trunc', t);
  ELSE
    EXECUTE format('GRANT SELECT, INSERT, UPDATE, DELETE ON %s TO hos_app', t);
  END IF;
END $$;

CREATE OR REPLACE FUNCTION app.versioned(p_table regclass) RETURNS void LANGUAGE plpgsql AS $$
BEGIN
  EXECUTE format('DROP TRIGGER IF EXISTS %I ON %s', split_part(p_table::text,'.',-1)||'_ver', p_table);
  EXECUTE format('CREATE TRIGGER %I BEFORE UPDATE ON %s FOR EACH ROW EXECUTE FUNCTION app.bump_version()', split_part(p_table::text,'.',-1)||'_ver', p_table);
END $$;

-- ---------- tenants (RLS by id; only hos_platform may create/suspend) ----------
CREATE TABLE tenants (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  legal_name text NOT NULL, display_name text NOT NULL,
  status text NOT NULL DEFAULT 'trial' CHECK (status IN ('trial','active','suspended','closed')),
  timezone text NOT NULL DEFAULT 'Asia/Kolkata', default_currency char(3) NOT NULL DEFAULT 'INR',
  created_at timestamptz NOT NULL DEFAULT now(), updated_at timestamptz NOT NULL DEFAULT now(), version int NOT NULL DEFAULT 1
);
ALTER TABLE tenants ENABLE ROW LEVEL SECURITY; ALTER TABLE tenants FORCE ROW LEVEL SECURITY;
REVOKE ALL ON tenants FROM PUBLIC;
GRANT SELECT ON tenants TO hos_app;
GRANT SELECT, INSERT, UPDATE ON tenants TO hos_platform;
CREATE POLICY tenant_self ON tenants FOR SELECT TO hos_app USING (id = app.tenant_id());
CREATE POLICY platform_all ON tenants FOR ALL TO hos_platform USING (true) WITH CHECK (true);
SELECT app.versioned('tenants');

-- ---------- org structure ----------
CREATE TABLE legal_entities (
  tenant_id uuid NOT NULL REFERENCES tenants(id), id uuid NOT NULL DEFAULT gen_random_uuid(),
  legal_name text NOT NULL, gstin text CHECK (gstin ~ '^[0-9]{2}[A-Z]{5}[0-9]{4}[A-Z][1-9A-Z]Z[0-9A-Z]$'),
  state_code char(2), currency char(3) NOT NULL DEFAULT 'INR', status text NOT NULL DEFAULT 'active',
  created_at timestamptz NOT NULL DEFAULT now(), updated_at timestamptz NOT NULL DEFAULT now(), version int NOT NULL DEFAULT 1,
  PRIMARY KEY (tenant_id, id), UNIQUE (tenant_id, gstin)
);
CREATE TABLE properties (
  tenant_id uuid NOT NULL REFERENCES tenants(id), id uuid NOT NULL DEFAULT gen_random_uuid(),
  legal_entity_id uuid NOT NULL, code text NOT NULL, name text NOT NULL,
  property_type text NOT NULL CHECK (property_type IN ('hotel','restaurant','mixed')),
  timezone text NOT NULL DEFAULT 'Asia/Kolkata', currency char(3) NOT NULL DEFAULT 'INR',
  business_day_cutoff time NOT NULL DEFAULT '04:00', address jsonb NOT NULL DEFAULT '{}',
  status text NOT NULL DEFAULT 'active' CHECK (status IN ('active','inactive')),
  created_at timestamptz NOT NULL DEFAULT now(), updated_at timestamptz NOT NULL DEFAULT now(), version int NOT NULL DEFAULT 1,
  PRIMARY KEY (tenant_id, id), UNIQUE (tenant_id, code),
  FOREIGN KEY (tenant_id, legal_entity_id) REFERENCES legal_entities (tenant_id, id)
);
CREATE TABLE outlets (
  tenant_id uuid NOT NULL, id uuid NOT NULL DEFAULT gen_random_uuid(), property_id uuid NOT NULL,
  code text NOT NULL, name text NOT NULL, outlet_type text NOT NULL DEFAULT 'restaurant' CHECK (outlet_type IN ('restaurant','bar','cafe','banquet','room_service','kitchen')),
  status text NOT NULL DEFAULT 'active', created_at timestamptz NOT NULL DEFAULT now(), updated_at timestamptz NOT NULL DEFAULT now(), version int NOT NULL DEFAULT 1,
  PRIMARY KEY (tenant_id, id), UNIQUE (tenant_id, property_id, code),
  FOREIGN KEY (tenant_id, property_id) REFERENCES properties (tenant_id, id)
);
-- outlet must be unique per (tenant, property, id) so children can bind outlet AND property together
ALTER TABLE outlets ADD CONSTRAINT outlets_tpi UNIQUE (tenant_id, property_id, id);
CREATE TABLE departments (
  tenant_id uuid NOT NULL, id uuid NOT NULL DEFAULT gen_random_uuid(), property_id uuid,
  code text NOT NULL, name text NOT NULL, status text NOT NULL DEFAULT 'active',
  PRIMARY KEY (tenant_id, id), UNIQUE (tenant_id, code),
  FOREIGN KEY (tenant_id, property_id) REFERENCES properties (tenant_id, id)
);
SELECT app.protect('legal_entities'); SELECT app.protect('properties','id'); SELECT app.protect('outlets','property_id'); SELECT app.protect('departments','property_id');
SELECT app.versioned('legal_entities'); SELECT app.versioned('properties'); SELECT app.versioned('outlets');

-- ---------- global identity tables (no tenant_id by design; allow-listed in validate.sh) ----------
CREATE TABLE users (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  email text NOT NULL, phone text, password_hash text NOT NULL, display_name text NOT NULL,
  status text NOT NULL DEFAULT 'active' CHECK (status IN ('active','locked','disabled')),
  failed_logins int NOT NULL DEFAULT 0, locked_until timestamptz,
  is_platform_admin boolean NOT NULL DEFAULT false,
  created_at timestamptz NOT NULL DEFAULT now(), updated_at timestamptz NOT NULL DEFAULT now(), version int NOT NULL DEFAULT 1
);
CREATE UNIQUE INDEX users_email_uq ON users (lower(email));
CREATE TABLE user_tenants (  -- directory so login can list a user's tenants before tenant context exists
  user_id uuid NOT NULL REFERENCES users(id), tenant_id uuid NOT NULL REFERENCES tenants(id), PRIMARY KEY (user_id, tenant_id)
);
CREATE TABLE sessions (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(), user_id uuid NOT NULL REFERENCES users(id),
  session_hash bytea NOT NULL UNIQUE, active_tenant_id uuid REFERENCES tenants(id),
  mfa_verified_at timestamptz, step_up_until timestamptz,
  created_at timestamptz NOT NULL DEFAULT now(), last_seen_at timestamptz NOT NULL DEFAULT now(),
  expires_at timestamptz NOT NULL, revoked_at timestamptz, ip_hash bytea, user_agent_class text
);
CREATE TABLE mfa_methods (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(), user_id uuid NOT NULL REFERENCES users(id),
  method text NOT NULL CHECK (method IN ('totp')), secret_ciphertext bytea NOT NULL, confirmed_at timestamptz,
  created_at timestamptz NOT NULL DEFAULT now(), UNIQUE (user_id, method)
);
CREATE TABLE mfa_recovery_codes (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(), user_id uuid NOT NULL REFERENCES users(id),
  code_hash bytea NOT NULL, used_at timestamptz, created_at timestamptz NOT NULL DEFAULT now()
);
CREATE TABLE permissions (  -- global catalogue, seeded from docs/build/RBAC.md; read-only to runtime
  code text PRIMARY KEY CHECK (code ~ '^[a-z_]+(\.[a-z_]+){2,3}$'), description text NOT NULL, sensitive boolean NOT NULL DEFAULT false
);
REVOKE ALL ON users, user_tenants, sessions, mfa_methods, mfa_recovery_codes, permissions FROM PUBLIC;
GRANT SELECT, INSERT, UPDATE ON users, user_tenants, mfa_methods TO hos_app;
GRANT SELECT, INSERT, UPDATE, DELETE ON sessions, mfa_recovery_codes TO hos_app;
GRANT SELECT ON permissions TO hos_app;
GRANT SELECT, INSERT, UPDATE ON users, user_tenants TO hos_platform;
SELECT app.versioned('users');


-- Global directory so PUBLIC (guest/QR) requests can find the tenant from a public slug before any tenant context exists. No PII.
CREATE TABLE public_property_directory (
  public_slug text PRIMARY KEY CHECK (public_slug ~ '^[a-z0-9][a-z0-9-]{2,62}$'), tenant_id uuid NOT NULL, property_id uuid NOT NULL,
  FOREIGN KEY (tenant_id, property_id) REFERENCES properties (tenant_id, id), UNIQUE (tenant_id, property_id)
);
REVOKE ALL ON public_property_directory FROM PUBLIC;
GRANT SELECT, INSERT, UPDATE, DELETE ON public_property_directory TO hos_app;

-- ---------- RBAC (tenant-scoped) ----------
CREATE TABLE tenant_memberships (
  tenant_id uuid NOT NULL REFERENCES tenants(id), id uuid NOT NULL DEFAULT gen_random_uuid(), user_id uuid NOT NULL REFERENCES users(id),
  status text NOT NULL DEFAULT 'active' CHECK (status IN ('invited','active','suspended','removed')),
  mfa_required boolean NOT NULL DEFAULT true, created_at timestamptz NOT NULL DEFAULT now(), updated_at timestamptz NOT NULL DEFAULT now(), version int NOT NULL DEFAULT 1,
  PRIMARY KEY (tenant_id, id), UNIQUE (tenant_id, user_id)
);
CREATE TABLE roles (
  tenant_id uuid NOT NULL REFERENCES tenants(id), id uuid NOT NULL DEFAULT gen_random_uuid(), code text NOT NULL, name text NOT NULL,
  is_system boolean NOT NULL DEFAULT false, created_at timestamptz NOT NULL DEFAULT now(), updated_at timestamptz NOT NULL DEFAULT now(), version int NOT NULL DEFAULT 1,
  PRIMARY KEY (tenant_id, id), UNIQUE (tenant_id, code)
);
CREATE TABLE role_permissions (
  tenant_id uuid NOT NULL, role_id uuid NOT NULL, permission_code text NOT NULL REFERENCES permissions(code),
  PRIMARY KEY (tenant_id, role_id, permission_code), FOREIGN KEY (tenant_id, role_id) REFERENCES roles (tenant_id, id) ON DELETE CASCADE
);
CREATE TABLE membership_role_assignments (
  tenant_id uuid NOT NULL, id uuid NOT NULL DEFAULT gen_random_uuid(), membership_id uuid NOT NULL, role_id uuid NOT NULL,
  scope_type text NOT NULL CHECK (scope_type IN ('tenant','property','outlet','department')),
  property_id uuid, outlet_id uuid, department_id uuid, granted_by uuid NOT NULL REFERENCES users(id), granted_at timestamptz NOT NULL DEFAULT now(),
  PRIMARY KEY (tenant_id, id),
  FOREIGN KEY (tenant_id, membership_id) REFERENCES tenant_memberships (tenant_id, id),
  FOREIGN KEY (tenant_id, role_id) REFERENCES roles (tenant_id, id),
  FOREIGN KEY (tenant_id, property_id) REFERENCES properties (tenant_id, id),
  FOREIGN KEY (tenant_id, outlet_id) REFERENCES outlets (tenant_id, id),
  FOREIGN KEY (tenant_id, department_id) REFERENCES departments (tenant_id, id),
  CHECK ((scope_type='tenant'     AND property_id IS NULL AND outlet_id IS NULL AND department_id IS NULL)
      OR (scope_type='property'   AND property_id IS NOT NULL AND outlet_id IS NULL)
      OR (scope_type='outlet'     AND outlet_id IS NOT NULL AND property_id IS NOT NULL)
      OR (scope_type='department' AND department_id IS NOT NULL))
);
CREATE UNIQUE INDEX mra_uq ON membership_role_assignments (tenant_id, membership_id, role_id, scope_type, coalesce(property_id,'00000000-0000-0000-0000-000000000000'), coalesce(outlet_id,'00000000-0000-0000-0000-000000000000'), coalesce(department_id,'00000000-0000-0000-0000-000000000000'));
CREATE TABLE invitations (
  tenant_id uuid NOT NULL, id uuid NOT NULL DEFAULT gen_random_uuid(), email text NOT NULL, role_id uuid NOT NULL,
  token_hash bytea NOT NULL UNIQUE, invited_by uuid NOT NULL REFERENCES users(id), expires_at timestamptz NOT NULL, accepted_at timestamptz,
  created_at timestamptz NOT NULL DEFAULT now(), PRIMARY KEY (tenant_id, id), FOREIGN KEY (tenant_id, role_id) REFERENCES roles (tenant_id, id)
);
CREATE TABLE otp_challenges (  -- guest/customer OTP (phone/email); tenant-scoped, never stores plaintext code
  tenant_id uuid NOT NULL REFERENCES tenants(id), id uuid NOT NULL DEFAULT gen_random_uuid(), channel text NOT NULL CHECK (channel IN ('sms','email','whatsapp')),
  destination_hash bytea NOT NULL, code_hash bytea NOT NULL, purpose text NOT NULL, attempts int NOT NULL DEFAULT 0 CHECK (attempts <= 5),
  expires_at timestamptz NOT NULL, consumed_at timestamptz, created_at timestamptz NOT NULL DEFAULT now(), PRIMARY KEY (tenant_id, id)
);
SELECT app.protect('tenant_memberships'); SELECT app.protect('roles'); SELECT app.protect('role_permissions'); SELECT app.protect('membership_role_assignments');
SELECT app.protect('invitations'); SELECT app.protect('otp_challenges');
SELECT app.versioned('tenant_memberships'); SELECT app.versioned('roles');

-- ---------- audit, idempotency, outbox, files ----------
CREATE TABLE audit_events (
  tenant_id uuid NOT NULL REFERENCES tenants(id), id uuid NOT NULL DEFAULT gen_random_uuid(), occurred_at timestamptz NOT NULL DEFAULT now(),
  actor_user_id uuid, actor_type text NOT NULL CHECK (actor_type IN ('user','guest','integration','system')), approver_user_id uuid,
  property_id uuid, action text NOT NULL, entity_type text NOT NULL, entity_id uuid, reason text,
  before_safe jsonb, after_safe jsonb, request_id text, ip_hash bytea,
  PRIMARY KEY (tenant_id, id)
);
CREATE INDEX audit_events_ent ON audit_events (tenant_id, entity_type, entity_id, occurred_at DESC);
CREATE TABLE idempotency_records (
  tenant_id uuid NOT NULL REFERENCES tenants(id), id uuid NOT NULL DEFAULT gen_random_uuid(), operation text NOT NULL, key text NOT NULL CHECK (length(key) BETWEEN 8 AND 128),
  request_hash bytea NOT NULL, status text NOT NULL DEFAULT 'in_progress' CHECK (status IN ('in_progress','completed')),
  response_status int, response_body jsonb, created_at timestamptz NOT NULL DEFAULT now(), expires_at timestamptz NOT NULL DEFAULT now() + interval '48 hours',
  PRIMARY KEY (tenant_id, id), UNIQUE (tenant_id, operation, key)
);
CREATE TABLE outbox_events (
  tenant_id uuid NOT NULL REFERENCES tenants(id), id uuid NOT NULL DEFAULT gen_random_uuid(), aggregate_type text NOT NULL, aggregate_id uuid NOT NULL,
  event_type text NOT NULL, payload jsonb NOT NULL, created_at timestamptz NOT NULL DEFAULT now(), available_at timestamptz NOT NULL DEFAULT now(),
  processed_at timestamptz, attempts int NOT NULL DEFAULT 0, last_error text, PRIMARY KEY (tenant_id, id)
);
CREATE INDEX outbox_pending ON outbox_events (available_at) WHERE processed_at IS NULL;
CREATE TABLE file_objects (
  tenant_id uuid NOT NULL REFERENCES tenants(id), id uuid NOT NULL DEFAULT gen_random_uuid(), property_id uuid,
  storage_key text NOT NULL UNIQUE, original_name text NOT NULL, content_type text NOT NULL CHECK (content_type IN ('application/pdf','image/jpeg','image/png','image/webp','text/csv','application/vnd.openxmlformats-officedocument.spreadsheetml.sheet')),
  size_bytes bigint NOT NULL CHECK (size_bytes BETWEEN 1 AND 20971520), sha256 bytea NOT NULL,
  scan_status text NOT NULL DEFAULT 'pending' CHECK (scan_status IN ('pending','clean','quarantined')),
  classification text NOT NULL DEFAULT 'internal' CHECK (classification IN ('public','internal','pii','id_document','financial')),
  uploaded_by uuid, created_at timestamptz NOT NULL DEFAULT now(), delete_after timestamptz, deleted_at timestamptz,
  PRIMARY KEY (tenant_id, id), FOREIGN KEY (tenant_id, property_id) REFERENCES properties (tenant_id, id)
);
SELECT app.protect('audit_events','property_id', true);
SELECT app.protect('idempotency_records'); SELECT app.protect('outbox_events'); SELECT app.protect('file_objects','property_id');
