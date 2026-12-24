-- Structural checks. Run as superuser against the migrated scratch DB. Raises on the first failing rule, listing offenders.
\set ON_ERROR_STOP on
CREATE TEMP TABLE global_ok(t text); INSERT INTO global_ok VALUES ('tenants'),('users'),('user_tenants'),('sessions'),('mfa_methods'),('mfa_recovery_codes'),('permissions'),('plans'),('plan_entitlements'),('announcements'),('provider_account_directory'),('webhook_receipts'),('public_property_directory');
CREATE TEMP TABLE append_only(t text); INSERT INTO append_only VALUES ('audit_events'),('subscription_invoices'),('payment_allocations'),('cash_movements'),('reservation_status_history'),('folio_entries'),('qr_scan_events'),('kitchen_ticket_events'),('inventory_ledger_entries'),('asset_depreciation_entries'),('customer_consents'),('loyalty_ledger_entries'),('attendance_records'),('payslips');
DO $$
DECLARE bad text;
BEGIN
  -- 1. every public table is tenant-scoped with FORCED RLS + a policy, or explicitly global
  SELECT string_agg(c.relname, ', ') INTO bad FROM pg_class c JOIN pg_namespace n ON n.oid=c.relnamespace
   WHERE n.nspname='public' AND c.relkind='r' AND c.relname NOT IN (SELECT t FROM global_ok)
     AND NOT (EXISTS (SELECT 1 FROM pg_attribute a WHERE a.attrelid=c.oid AND a.attname='tenant_id' AND NOT a.attisdropped) AND c.relrowsecurity AND c.relforcerowsecurity
              AND EXISTS (SELECT 1 FROM pg_policy p WHERE p.polrelid=c.oid));
  IF bad IS NOT NULL THEN RAISE EXCEPTION 'tables missing tenant_id / forced RLS / policy: %', bad; END IF;
  RAISE NOTICE 'PASS: every tenant table has tenant_id + FORCE RLS + policy';
  SELECT string_agg(relname, ', ') INTO bad FROM pg_class WHERE relname='tenants' AND NOT (relrowsecurity AND relforcerowsecurity);
  IF bad IS NOT NULL THEN RAISE EXCEPTION 'tenants must have forced RLS'; END IF;
  -- 2. tenant_id is the first column of every primary key of a tenant table
  SELECT string_agg(c.relname, ', ') INTO bad FROM pg_constraint k JOIN pg_class c ON c.oid=k.conrelid JOIN pg_namespace n ON n.oid=c.relnamespace
   WHERE n.nspname='public' AND k.contype='p' AND c.relname NOT IN (SELECT t FROM global_ok)
     AND (SELECT attname FROM pg_attribute WHERE attrelid=c.oid AND attnum=k.conkey[1]) <> 'tenant_id';
  IF bad IS NOT NULL THEN RAISE EXCEPTION 'primary key must start with tenant_id: %', bad; END IF;
  RAISE NOTICE 'PASS: all tenant primary keys start with tenant_id';
  -- 3. every FK between two tenant tables is composite and includes tenant_id on both sides
  SELECT string_agg(k.conname, ', ') INTO bad FROM pg_constraint k
   JOIN pg_attribute ca ON ca.attrelid=k.conrelid AND ca.attname='tenant_id' AND NOT ca.attisdropped
   JOIN pg_attribute pa ON pa.attrelid=k.confrelid AND pa.attname='tenant_id' AND NOT pa.attisdropped
   WHERE k.contype='f' AND NOT (ca.attnum = ANY(k.conkey) AND pa.attnum = ANY(k.confkey));
  IF bad IS NOT NULL THEN RAISE EXCEPTION 'cross-tenant-capable foreign keys: %', bad; END IF;
  RAISE NOTICE 'PASS: all tenant-to-tenant foreign keys are composite with tenant_id';
  -- 4. money and quantities: no float types anywhere; *_minor columns are bigint
  SELECT string_agg(table_name||'.'||column_name, ', ') INTO bad FROM information_schema.columns WHERE table_schema='public' AND data_type IN ('real','double precision');
  IF bad IS NOT NULL THEN RAISE EXCEPTION 'float columns found: %', bad; END IF;
  SELECT string_agg(table_name||'.'||column_name, ', ') INTO bad FROM information_schema.columns WHERE table_schema='public' AND column_name LIKE '%\_minor' AND data_type <> 'bigint';
  IF bad IS NOT NULL THEN RAISE EXCEPTION 'money columns not bigint: %', bad; END IF;
  RAISE NOTICE 'PASS: no float columns; every *_minor column is bigint';
  -- 5. runtime role hygiene
  IF EXISTS (SELECT 1 FROM pg_roles WHERE rolname IN ('hos_app','hos_platform') AND (rolsuper OR rolbypassrls OR rolcreaterole OR rolcreatedb)) THEN RAISE EXCEPTION 'runtime roles are over-privileged'; END IF;
  SELECT string_agg(c.relname, ', ') INTO bad FROM pg_class c JOIN pg_namespace n ON n.oid=c.relnamespace WHERE n.nspname IN ('public','app') AND c.relkind IN ('r','v','S') AND pg_get_userbyid(c.relowner) IN ('hos_app','hos_platform');
  IF bad IS NOT NULL THEN RAISE EXCEPTION 'runtime role owns objects: %', bad; END IF;
  IF has_schema_privilege('hos_app','public','CREATE') THEN RAISE EXCEPTION 'hos_app can create objects in public'; END IF;
  RAISE NOTICE 'PASS: runtime roles are not superuser/bypassrls/owner and cannot create objects';
  -- 6. append-only tables: trigger present and no UPDATE/DELETE grant to runtime
  SELECT string_agg(t, ', ') INTO bad FROM append_only a WHERE NOT EXISTS (SELECT 1 FROM pg_trigger g WHERE g.tgrelid=('public.'||a.t)::regclass AND g.tgname=a.t||'_no_mut')
        OR has_table_privilege('hos_app','public.'||a.t,'UPDATE') OR has_table_privilege('hos_app','public.'||a.t,'DELETE') OR has_table_privilege('hos_app','public.'||a.t,'TRUNCATE');
  IF bad IS NOT NULL THEN RAISE EXCEPTION 'append-only enforcement missing on: %', bad; END IF;
  RAISE NOTICE 'PASS: 14 append-only tables blocked by trigger and by grants';
  -- 7. exclusion / uniqueness guards that stop double booking and negative stock exist
  FOR bad IN SELECT x FROM unnest(ARRAY['no_room_double_booking','no_table_double_booking','no_overbooking','no_negative_stock','no_overlapping_shifts','no_overlapping_periods','no_negative_points']) x
             WHERE NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname=x) LOOP RAISE EXCEPTION 'missing guard constraint %', bad; END LOOP;
  FOR bad IN SELECT x FROM unnest(ARRAY['one_active_session_per_table','one_inhouse_stay_per_room','one_open_shift_per_drawer','folio_source_once','journal_source_once']) x
             WHERE NOT EXISTS (SELECT 1 FROM pg_indexes WHERE indexname=x) LOOP RAISE EXCEPTION 'missing guard index %', bad; END LOOP;
  RAISE NOTICE 'PASS: double-booking, overbooking, negative-stock and duplicate-posting guards present';
  RAISE NOTICE 'STRUCTURE CHECKS: ALL PASSED (% tables)', (SELECT count(*) FROM pg_class c JOIN pg_namespace n ON n.oid=c.relnamespace WHERE n.nspname='public' AND c.relkind='r');
END $$;
