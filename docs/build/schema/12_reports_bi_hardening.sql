-- PHASE 12 REPORTS/BI + SHARED UTILITIES + HARDENING. BI reads source domains; it never mutates them.
\set ON_ERROR_STOP on
CREATE TABLE metric_definitions (tenant_id uuid NOT NULL, code text NOT NULL, name text NOT NULL, definition text NOT NULL, owner_domain text NOT NULL, version int NOT NULL DEFAULT 1, PRIMARY KEY (tenant_id, code, version));
CREATE TABLE metric_snapshots (tenant_id uuid NOT NULL, id uuid NOT NULL DEFAULT gen_random_uuid(), metric_code text NOT NULL, property_id uuid, business_date date NOT NULL, value_numeric numeric(20,4) NOT NULL, computed_at timestamptz NOT NULL DEFAULT now(),
  PRIMARY KEY (tenant_id, id), FOREIGN KEY (tenant_id, property_id) REFERENCES properties (tenant_id, id));
CREATE UNIQUE INDEX metric_snapshot_once ON metric_snapshots (tenant_id, metric_code, coalesce(property_id,'00000000-0000-0000-0000-000000000000'), business_date);
CREATE TABLE saved_dashboards (tenant_id uuid NOT NULL, id uuid NOT NULL DEFAULT gen_random_uuid(), owner_user_id uuid NOT NULL REFERENCES users(id), name text NOT NULL, definition jsonb NOT NULL, shared boolean NOT NULL DEFAULT false, version int NOT NULL DEFAULT 1, updated_at timestamptz NOT NULL DEFAULT now(), PRIMARY KEY (tenant_id, id));
CREATE TABLE scheduled_reports (tenant_id uuid NOT NULL, id uuid NOT NULL DEFAULT gen_random_uuid(), report_code text NOT NULL, cron text NOT NULL, recipients jsonb NOT NULL, format text NOT NULL CHECK (format IN ('pdf','csv','xlsx')), enabled boolean NOT NULL DEFAULT true, created_by uuid NOT NULL REFERENCES users(id), PRIMARY KEY (tenant_id, id));
CREATE TABLE export_jobs (
  tenant_id uuid NOT NULL, id uuid NOT NULL DEFAULT gen_random_uuid(), requested_by uuid NOT NULL REFERENCES users(id), report_code text NOT NULL, params jsonb NOT NULL DEFAULT '{}', status text NOT NULL DEFAULT 'queued' CHECK (status IN ('queued','running','done','failed','expired')),
  file_id uuid, row_count bigint, approved_by uuid, created_at timestamptz NOT NULL DEFAULT now(), finished_at timestamptz, expires_at timestamptz, PRIMARY KEY (tenant_id, id), FOREIGN KEY (tenant_id, file_id) REFERENCES file_objects (tenant_id, id)
);
CREATE TABLE import_jobs (
  tenant_id uuid NOT NULL, id uuid NOT NULL DEFAULT gen_random_uuid(), requested_by uuid NOT NULL REFERENCES users(id), import_type text NOT NULL, file_id uuid NOT NULL, status text NOT NULL DEFAULT 'validating' CHECK (status IN ('validating','needs_review','applying','done','failed')),
  rows_total int, rows_failed int, error_report_file_id uuid, created_at timestamptz NOT NULL DEFAULT now(), PRIMARY KEY (tenant_id, id), FOREIGN KEY (tenant_id, file_id) REFERENCES file_objects (tenant_id, id)
);
CREATE TABLE api_clients (tenant_id uuid NOT NULL, id uuid NOT NULL DEFAULT gen_random_uuid(), name text NOT NULL, key_hash bytea NOT NULL UNIQUE, scopes text[] NOT NULL, status text NOT NULL DEFAULT 'active', last_used_at timestamptz, created_at timestamptz NOT NULL DEFAULT now(), PRIMARY KEY (tenant_id, id));
CREATE TABLE integration_connections (tenant_id uuid NOT NULL, id uuid NOT NULL DEFAULT gen_random_uuid(), provider text NOT NULL, kind text NOT NULL CHECK (kind IN ('payment','messaging','channel_manager','accounting','biometric')), secret_ref text, config jsonb NOT NULL DEFAULT '{}', status text NOT NULL DEFAULT 'disabled', PRIMARY KEY (tenant_id, id), UNIQUE (tenant_id, provider, kind));
SELECT app.protect('metric_definitions'); SELECT app.protect('metric_snapshots'); SELECT app.protect('saved_dashboards'); SELECT app.protect('scheduled_reports'); SELECT app.protect('export_jobs'); SELECT app.protect('import_jobs');
SELECT app.protect('api_clients'); SELECT app.protect('integration_connections');
-- Retention helper: nothing is hard-deleted except through this audited function (files and expired idempotency/otp rows only).
CREATE OR REPLACE FUNCTION app.purge_expired() RETURNS jsonb LANGUAGE plpgsql AS $$
DECLARE a int; b int; BEGIN
  DELETE FROM idempotency_records WHERE tenant_id = app.tenant_id() AND expires_at < now(); GET DIAGNOSTICS a = ROW_COUNT;
  DELETE FROM otp_challenges WHERE tenant_id = app.tenant_id() AND expires_at < now() - interval '1 day'; GET DIAGNOSTICS b = ROW_COUNT;
  RETURN jsonb_build_object('idempotency', a, 'otp', b);
END $$;
