-- PHASE 09 FINANCE: chart of accounts, periods, double-entry journals (balanced + immutable once posted), bank, budgets, assets, AP.
\set ON_ERROR_STOP on
CREATE TABLE chart_of_accounts (
  tenant_id uuid NOT NULL, id uuid NOT NULL DEFAULT gen_random_uuid(), legal_entity_id uuid NOT NULL, code text NOT NULL, name text NOT NULL, account_type text NOT NULL CHECK (account_type IN ('asset','liability','equity','income','expense')),
  parent_id uuid, is_postable boolean NOT NULL DEFAULT true, status text NOT NULL DEFAULT 'active', PRIMARY KEY (tenant_id, id), UNIQUE (tenant_id, legal_entity_id, code), UNIQUE (tenant_id, legal_entity_id, id),
  FOREIGN KEY (tenant_id, legal_entity_id) REFERENCES legal_entities (tenant_id, id), FOREIGN KEY (tenant_id, parent_id) REFERENCES chart_of_accounts (tenant_id, id)
);
CREATE TABLE accounting_periods (
  tenant_id uuid NOT NULL, id uuid NOT NULL DEFAULT gen_random_uuid(), legal_entity_id uuid NOT NULL, during daterange NOT NULL, status text NOT NULL DEFAULT 'open' CHECK (status IN ('open','closed')), closed_by uuid, closed_at timestamptz,
  PRIMARY KEY (tenant_id, id), UNIQUE (tenant_id, legal_entity_id, id), FOREIGN KEY (tenant_id, legal_entity_id) REFERENCES legal_entities (tenant_id, id),
  CONSTRAINT no_overlapping_periods EXCLUDE USING gist (tenant_id WITH =, legal_entity_id WITH =, during WITH &&)
);
CREATE TABLE cost_centres (tenant_id uuid NOT NULL, id uuid NOT NULL DEFAULT gen_random_uuid(), code text NOT NULL, name text NOT NULL, property_id uuid, PRIMARY KEY (tenant_id, id), UNIQUE (tenant_id, code), FOREIGN KEY (tenant_id, property_id) REFERENCES properties (tenant_id, id));
CREATE TABLE journal_entries (
  tenant_id uuid NOT NULL, id uuid NOT NULL DEFAULT gen_random_uuid(), legal_entity_id uuid NOT NULL, period_id uuid NOT NULL, entry_date date NOT NULL, status text NOT NULL DEFAULT 'draft' CHECK (status IN ('draft','posted')),
  source_type text NOT NULL, source_id uuid, memo text, reverses_id uuid, posted_at timestamptz, posted_by uuid, created_by uuid NOT NULL, created_at timestamptz NOT NULL DEFAULT now(),
  PRIMARY KEY (tenant_id, id), UNIQUE (tenant_id, legal_entity_id, id), FOREIGN KEY (tenant_id, legal_entity_id, period_id) REFERENCES accounting_periods (tenant_id, legal_entity_id, id), FOREIGN KEY (tenant_id, reverses_id) REFERENCES journal_entries (tenant_id, id),
  CHECK (status = 'draft' OR (posted_at IS NOT NULL AND posted_by IS NOT NULL)), CHECK (posted_by IS NULL OR posted_by <> created_by OR source_type <> 'manual')
);
CREATE UNIQUE INDEX journal_source_once ON journal_entries (tenant_id, legal_entity_id, source_type, source_id) WHERE source_id IS NOT NULL AND reverses_id IS NULL AND status = 'posted';
CREATE TABLE journal_lines (
  tenant_id uuid NOT NULL, id uuid NOT NULL DEFAULT gen_random_uuid(), legal_entity_id uuid NOT NULL, entry_id uuid NOT NULL, line_no int NOT NULL, account_id uuid NOT NULL, debit_minor bigint NOT NULL DEFAULT 0 CHECK (debit_minor >= 0), credit_minor bigint NOT NULL DEFAULT 0 CHECK (credit_minor >= 0),
  cost_centre_id uuid, property_id uuid, memo text, PRIMARY KEY (tenant_id, id), UNIQUE (tenant_id, entry_id, line_no), CHECK ((debit_minor = 0) <> (credit_minor = 0)),
  FOREIGN KEY (tenant_id, legal_entity_id, entry_id) REFERENCES journal_entries (tenant_id, legal_entity_id, id), FOREIGN KEY (tenant_id, legal_entity_id, account_id) REFERENCES chart_of_accounts (tenant_id, legal_entity_id, id),
  FOREIGN KEY (tenant_id, cost_centre_id) REFERENCES cost_centres (tenant_id, id), FOREIGN KEY (tenant_id, property_id) REFERENCES properties (tenant_id, id)
);
CREATE OR REPLACE FUNCTION app.guard_journal_entry() RETURNS trigger LANGUAGE plpgsql AS $$
DECLARE d bigint; c bigint; n int; pst text;
BEGIN
  IF TG_OP = 'DELETE' THEN
    IF OLD.status = 'posted' THEN RAISE EXCEPTION 'posted journal is immutable' USING ERRCODE='42501'; END IF; RETURN OLD;
  END IF;
  IF OLD.status = 'posted' THEN RAISE EXCEPTION 'posted journal is immutable' USING ERRCODE='42501'; END IF;
  IF NEW.status = 'posted' THEN
    SELECT COALESCE(sum(debit_minor),0), COALESCE(sum(credit_minor),0), count(*) INTO d, c, n FROM journal_lines WHERE tenant_id = NEW.tenant_id AND entry_id = NEW.id;
    IF n < 2 OR d <> c THEN RAISE EXCEPTION 'journal not balanced (debit %, credit %)', d, c USING ERRCODE='23514'; END IF;
    SELECT status INTO pst FROM accounting_periods WHERE tenant_id = NEW.tenant_id AND id = NEW.period_id;
    IF pst <> 'open' THEN RAISE EXCEPTION 'accounting period is closed' USING ERRCODE='23514'; END IF;
  END IF;
  RETURN NEW;
END $$;
CREATE TRIGGER journal_entries_guard BEFORE UPDATE OR DELETE ON journal_entries FOR EACH ROW EXECUTE FUNCTION app.guard_journal_entry();
CREATE OR REPLACE FUNCTION app.guard_journal_lines() RETURNS trigger LANGUAGE plpgsql AS $$
DECLARE st text;
BEGIN SELECT status INTO st FROM journal_entries WHERE tenant_id = COALESCE(NEW.tenant_id, OLD.tenant_id) AND id = COALESCE(NEW.entry_id, OLD.entry_id);
  IF st = 'posted' THEN RAISE EXCEPTION 'lines of a posted journal are immutable' USING ERRCODE='42501'; END IF; RETURN COALESCE(NEW, OLD); END $$;
CREATE TRIGGER journal_lines_guard BEFORE INSERT OR UPDATE OR DELETE ON journal_lines FOR EACH ROW EXECUTE FUNCTION app.guard_journal_lines();
CREATE TABLE ap_bills (  -- supplier invoices for 3-way match (PO, GRN, bill)
  tenant_id uuid NOT NULL, id uuid NOT NULL DEFAULT gen_random_uuid(), legal_entity_id uuid NOT NULL, supplier_id uuid NOT NULL, po_id uuid, grn_id uuid, bill_number text NOT NULL, bill_date date NOT NULL, total_minor bigint NOT NULL CHECK (total_minor >= 0),
  match_status text NOT NULL DEFAULT 'unmatched' CHECK (match_status IN ('unmatched','matched','variance')), status text NOT NULL DEFAULT 'open' CHECK (status IN ('open','approved','paid','void')), journal_entry_id uuid,
  PRIMARY KEY (tenant_id, id), UNIQUE (tenant_id, supplier_id, bill_number), FOREIGN KEY (tenant_id, supplier_id) REFERENCES suppliers (tenant_id, id), FOREIGN KEY (tenant_id, po_id) REFERENCES purchase_orders (tenant_id, id),
  FOREIGN KEY (tenant_id, grn_id) REFERENCES goods_receipts (tenant_id, id), FOREIGN KEY (tenant_id, journal_entry_id) REFERENCES journal_entries (tenant_id, id)
);
CREATE TABLE bank_accounts (tenant_id uuid NOT NULL, id uuid NOT NULL DEFAULT gen_random_uuid(), legal_entity_id uuid NOT NULL, label text NOT NULL, account_last4 char(4), gl_account_id uuid, PRIMARY KEY (tenant_id, id), FOREIGN KEY (tenant_id, legal_entity_id) REFERENCES legal_entities (tenant_id, id));
CREATE TABLE bank_statement_lines (tenant_id uuid NOT NULL, id uuid NOT NULL DEFAULT gen_random_uuid(), bank_account_id uuid NOT NULL, txn_date date NOT NULL, amount_minor bigint NOT NULL CHECK (amount_minor <> 0), narration text, external_ref text, matched boolean NOT NULL DEFAULT false,
  PRIMARY KEY (tenant_id, id), UNIQUE (tenant_id, bank_account_id, external_ref), FOREIGN KEY (tenant_id, bank_account_id) REFERENCES bank_accounts (tenant_id, id));
CREATE TABLE reconciliation_matches (tenant_id uuid NOT NULL, id uuid NOT NULL DEFAULT gen_random_uuid(), statement_line_id uuid NOT NULL, journal_line_id uuid, settlement_line_id uuid, matched_by uuid NOT NULL, matched_at timestamptz NOT NULL DEFAULT now(),
  PRIMARY KEY (tenant_id, id), FOREIGN KEY (tenant_id, statement_line_id) REFERENCES bank_statement_lines (tenant_id, id), FOREIGN KEY (tenant_id, journal_line_id) REFERENCES journal_lines (tenant_id, id), FOREIGN KEY (tenant_id, settlement_line_id) REFERENCES settlement_lines (tenant_id, id));
CREATE TABLE budgets (tenant_id uuid NOT NULL, id uuid NOT NULL DEFAULT gen_random_uuid(), legal_entity_id uuid NOT NULL, fiscal_year text NOT NULL, cost_centre_id uuid, account_id uuid NOT NULL, amount_minor bigint NOT NULL CHECK (amount_minor >= 0), version int NOT NULL DEFAULT 1, updated_at timestamptz NOT NULL DEFAULT now(),
  PRIMARY KEY (tenant_id, id), UNIQUE (tenant_id, legal_entity_id, fiscal_year, account_id, cost_centre_id), FOREIGN KEY (tenant_id, legal_entity_id, account_id) REFERENCES chart_of_accounts (tenant_id, legal_entity_id, id));
CREATE TABLE fixed_assets (tenant_id uuid NOT NULL, id uuid NOT NULL DEFAULT gen_random_uuid(), legal_entity_id uuid NOT NULL, name text NOT NULL, cost_minor bigint NOT NULL CHECK (cost_minor > 0), acquired_on date NOT NULL, useful_life_months int NOT NULL CHECK (useful_life_months > 0), status text NOT NULL DEFAULT 'active',
  PRIMARY KEY (tenant_id, id), FOREIGN KEY (tenant_id, legal_entity_id) REFERENCES legal_entities (tenant_id, id));
CREATE TABLE asset_depreciation_entries (tenant_id uuid NOT NULL, id uuid NOT NULL DEFAULT gen_random_uuid(), asset_id uuid NOT NULL, period_id uuid NOT NULL, amount_minor bigint NOT NULL CHECK (amount_minor > 0), journal_entry_id uuid,
  PRIMARY KEY (tenant_id, id), UNIQUE (tenant_id, asset_id, period_id), FOREIGN KEY (tenant_id, asset_id) REFERENCES fixed_assets (tenant_id, id));
SELECT app.protect('chart_of_accounts'); SELECT app.protect('accounting_periods'); SELECT app.protect('cost_centres','property_id'); SELECT app.protect('journal_entries'); SELECT app.protect('journal_lines','property_id');
SELECT app.protect('ap_bills'); SELECT app.protect('bank_accounts'); SELECT app.protect('bank_statement_lines'); SELECT app.protect('reconciliation_matches'); SELECT app.protect('budgets'); SELECT app.protect('fixed_assets');
SELECT app.protect('asset_depreciation_entries', NULL, true);
