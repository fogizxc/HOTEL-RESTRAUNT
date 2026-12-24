-- PHASE 03 BILLING & PAYMENTS: tax codes, gapless invoices, payment intents (Razorpay), cash drawer, refunds, day-end.
-- Money = BIGINT minor units (paise) + currency. Never float. Run as hos_owner after 02.
\set ON_ERROR_STOP on
CREATE TABLE tax_codes (
  tenant_id uuid NOT NULL REFERENCES tenants(id), id uuid NOT NULL DEFAULT gen_random_uuid(), code text NOT NULL, name text NOT NULL,
  tax_type text NOT NULL CHECK (tax_type IN ('gst','service_charge','cess','exempt')), rate_bps int NOT NULL CHECK (rate_bps BETWEEN 0 AND 10000), hsn_sac text,
  effective_from date NOT NULL, effective_to date, PRIMARY KEY (tenant_id, id), UNIQUE (tenant_id, code, effective_from), CHECK (effective_to IS NULL OR effective_to > effective_from)
);
CREATE TABLE invoice_series (
  tenant_id uuid NOT NULL, id uuid NOT NULL DEFAULT gen_random_uuid(), legal_entity_id uuid NOT NULL, fiscal_year text NOT NULL CHECK (fiscal_year ~ '^[0-9]{2}-[0-9]{2}$'),
  series text NOT NULL, prefix text NOT NULL CHECK (length(prefix) BETWEEN 1 AND 3), last_number bigint NOT NULL DEFAULT 0 CHECK (last_number >= 0),
  PRIMARY KEY (tenant_id, id), UNIQUE (tenant_id, legal_entity_id, fiscal_year, series), FOREIGN KEY (tenant_id, legal_entity_id) REFERENCES legal_entities (tenant_id, id)
);
-- Gapless: call inside the SAME transaction that finalizes the invoice; row lock serialises, rollback releases the number.
CREATE OR REPLACE FUNCTION app.next_invoice_number(p_entity uuid, p_fy text, p_series text) RETURNS text LANGUAGE plpgsql AS $$
DECLARE n bigint; pref text;
BEGIN
  UPDATE invoice_series SET last_number = last_number + 1
   WHERE tenant_id = app.tenant_id() AND legal_entity_id = p_entity AND fiscal_year = p_fy AND series = p_series RETURNING last_number, prefix INTO n, pref;
  IF NOT FOUND THEN RAISE EXCEPTION 'invoice series not configured' USING ERRCODE='P0002'; END IF;
  RETURN format('%s/%s/%s', pref, p_fy, lpad(n::text, 6, '0'));
END $$;

CREATE TABLE invoices (
  tenant_id uuid NOT NULL, id uuid NOT NULL DEFAULT gen_random_uuid(), legal_entity_id uuid NOT NULL, property_id uuid NOT NULL, outlet_id uuid,
  kind text NOT NULL CHECK (kind IN ('tax_invoice','proforma','credit_note','debit_note')), status text NOT NULL DEFAULT 'draft' CHECK (status IN ('draft','finalized')),
  number text, issued_at timestamptz, source_type text NOT NULL CHECK (source_type IN ('order_bill','folio','reservation_deposit','manual')), source_id uuid NOT NULL,
  currency char(3) NOT NULL DEFAULT 'INR', subtotal_minor bigint NOT NULL, discount_minor bigint NOT NULL DEFAULT 0 CHECK (discount_minor >= 0),
  service_charge_minor bigint NOT NULL DEFAULT 0 CHECK (service_charge_minor >= 0), tax_minor bigint NOT NULL CHECK (tax_minor >= 0), round_off_minor bigint NOT NULL DEFAULT 0,
  total_minor bigint NOT NULL, buyer_name text, buyer_gstin text, place_of_supply char(2), original_invoice_id uuid, irn text,
  created_at timestamptz NOT NULL DEFAULT now(), updated_at timestamptz NOT NULL DEFAULT now(), version int NOT NULL DEFAULT 1,
  PRIMARY KEY (tenant_id, id), UNIQUE (tenant_id, property_id, id), UNIQUE (tenant_id, legal_entity_id, number),
  FOREIGN KEY (tenant_id, legal_entity_id) REFERENCES legal_entities (tenant_id, id), FOREIGN KEY (tenant_id, property_id) REFERENCES properties (tenant_id, id),
  FOREIGN KEY (tenant_id, original_invoice_id) REFERENCES invoices (tenant_id, id),
  CHECK (total_minor = subtotal_minor - discount_minor + service_charge_minor + tax_minor + round_off_minor),
  CHECK (status = 'draft' OR (number IS NOT NULL AND issued_at IS NOT NULL)), CHECK (number IS NULL OR length(number) <= 16),
  CHECK (kind NOT IN ('credit_note','debit_note') OR original_invoice_id IS NOT NULL)
);
CREATE TABLE invoice_lines (
  tenant_id uuid NOT NULL, id uuid NOT NULL DEFAULT gen_random_uuid(), property_id uuid NOT NULL, invoice_id uuid NOT NULL, line_no int NOT NULL, description text NOT NULL, hsn_sac text,
  quantity numeric(12,3) NOT NULL CHECK (quantity > 0), unit_price_minor bigint NOT NULL, discount_minor bigint NOT NULL DEFAULT 0, taxable_minor bigint NOT NULL,
  tax_code text, rate_bps int NOT NULL DEFAULT 0, cgst_minor bigint NOT NULL DEFAULT 0, sgst_minor bigint NOT NULL DEFAULT 0, igst_minor bigint NOT NULL DEFAULT 0, cess_minor bigint NOT NULL DEFAULT 0,
  PRIMARY KEY (tenant_id, id), UNIQUE (tenant_id, invoice_id, line_no), FOREIGN KEY (tenant_id, property_id, invoice_id) REFERENCES invoices (tenant_id, property_id, id)
);
-- Finalized invoices and their lines can never change or disappear; corrections = credit/debit note.
CREATE OR REPLACE FUNCTION app.guard_finalized_invoice() RETURNS trigger LANGUAGE plpgsql AS $$
DECLARE st text;
BEGIN
  IF TG_TABLE_NAME = 'invoices' THEN
    IF TG_OP IN ('UPDATE','DELETE') AND OLD.status = 'finalized' THEN RAISE EXCEPTION 'finalized invoice is immutable' USING ERRCODE='42501'; END IF;
  ELSE
    SELECT status INTO st FROM invoices WHERE tenant_id = COALESCE(NEW.tenant_id, OLD.tenant_id) AND id = COALESCE(NEW.invoice_id, OLD.invoice_id);
    IF st = 'finalized' THEN RAISE EXCEPTION 'lines of a finalized invoice are immutable' USING ERRCODE='42501'; END IF;
  END IF;
  RETURN COALESCE(NEW, OLD);
END $$;
CREATE TRIGGER invoices_guard BEFORE UPDATE OR DELETE ON invoices FOR EACH ROW EXECUTE FUNCTION app.guard_finalized_invoice();
CREATE TRIGGER invoice_lines_guard BEFORE INSERT OR UPDATE OR DELETE ON invoice_lines FOR EACH ROW EXECUTE FUNCTION app.guard_finalized_invoice();

CREATE TABLE payment_provider_accounts (
  tenant_id uuid NOT NULL REFERENCES tenants(id), id uuid NOT NULL DEFAULT gen_random_uuid(), provider text NOT NULL CHECK (provider IN ('razorpay')), account_ref text NOT NULL,
  mode text NOT NULL CHECK (mode IN ('test','live')), secret_ref text NOT NULL, -- pointer into the secret manager, never the secret
  status text NOT NULL DEFAULT 'active', PRIMARY KEY (tenant_id, id), UNIQUE (tenant_id, provider, mode)
);
CREATE TABLE provider_account_directory (  -- global: lets webhooks find the tenant before context exists. No secrets.
  provider text NOT NULL, account_ref text NOT NULL, mode text NOT NULL, tenant_id uuid NOT NULL REFERENCES tenants(id), PRIMARY KEY (provider, account_ref, mode)
);
CREATE TABLE webhook_receipts (  -- global, dedupe by provider event id (Razorpay: x-razorpay-event-id). Raw PII body is NOT stored.
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(), provider text NOT NULL, event_id text NOT NULL, event_type text, tenant_id uuid REFERENCES tenants(id),
  signature_valid boolean NOT NULL, body_sha256 bytea NOT NULL, provider_order_id text, provider_payment_id text, amount_minor bigint, currency char(3),
  received_at timestamptz NOT NULL DEFAULT now(), processed_at timestamptz, outcome text CHECK (outcome IN ('applied','ignored_duplicate','rejected_mismatch','rejected_signature','deferred_out_of_order','error')), UNIQUE (provider, event_id)
);
REVOKE ALL ON provider_account_directory, webhook_receipts FROM PUBLIC;
GRANT SELECT, INSERT, UPDATE ON provider_account_directory, webhook_receipts TO hos_app;

CREATE TABLE payment_intents (
  tenant_id uuid NOT NULL, id uuid NOT NULL DEFAULT gen_random_uuid(), property_id uuid NOT NULL, source_type text NOT NULL CHECK (source_type IN ('order_bill','folio','reservation_deposit','subscription')), source_id uuid NOT NULL,
  amount_minor bigint NOT NULL CHECK (amount_minor > 0), currency char(3) NOT NULL DEFAULT 'INR', provider text NOT NULL DEFAULT 'razorpay', provider_order_id text,
  status text NOT NULL DEFAULT 'created' CHECK (status IN ('created','requires_action','pending','captured','failed','cancelled','expired')),
  idempotency_key text NOT NULL, expires_at timestamptz NOT NULL, created_at timestamptz NOT NULL DEFAULT now(), updated_at timestamptz NOT NULL DEFAULT now(), version int NOT NULL DEFAULT 1,
  PRIMARY KEY (tenant_id, id), UNIQUE (tenant_id, provider, provider_order_id), UNIQUE (tenant_id, idempotency_key), FOREIGN KEY (tenant_id, property_id) REFERENCES properties (tenant_id, id)
);
CREATE TABLE payments (
  tenant_id uuid NOT NULL, id uuid NOT NULL DEFAULT gen_random_uuid(), property_id uuid NOT NULL, intent_id uuid, cash_shift_id uuid,
  tender text NOT NULL CHECK (tender IN ('online','cash','pos_card','upi_manual','room_charge','voucher')), method_detail text,
  amount_minor bigint NOT NULL CHECK (amount_minor > 0), currency char(3) NOT NULL DEFAULT 'INR', tip_minor bigint NOT NULL DEFAULT 0 CHECK (tip_minor >= 0),
  status text NOT NULL CHECK (status IN ('pending_collection','captured','failed','partially_refunded','refunded','disputed')), provider_payment_id text,
  captured_at timestamptz, refunded_minor bigint NOT NULL DEFAULT 0, collected_by uuid REFERENCES users(id), created_at timestamptz NOT NULL DEFAULT now(), updated_at timestamptz NOT NULL DEFAULT now(), version int NOT NULL DEFAULT 1,
  PRIMARY KEY (tenant_id, id), UNIQUE (tenant_id, property_id, id), UNIQUE (tenant_id, provider_payment_id), FOREIGN KEY (tenant_id, property_id) REFERENCES properties (tenant_id, id), FOREIGN KEY (tenant_id, intent_id) REFERENCES payment_intents (tenant_id, id),
  CHECK (refunded_minor BETWEEN 0 AND amount_minor), CHECK (tender <> 'online' OR provider_payment_id IS NOT NULL OR status IN ('failed','pending_collection')),
  CHECK (status <> 'captured' OR captured_at IS NOT NULL)
);
CREATE TABLE payment_allocations (
  tenant_id uuid NOT NULL, id uuid NOT NULL DEFAULT gen_random_uuid(), property_id uuid NOT NULL, payment_id uuid NOT NULL, target_type text NOT NULL CHECK (target_type IN ('invoice','bill','folio','reservation_deposit')),
  target_id uuid NOT NULL, amount_minor bigint NOT NULL CHECK (amount_minor <> 0), reverses_id uuid, created_at timestamptz NOT NULL DEFAULT now(),
  PRIMARY KEY (tenant_id, id), FOREIGN KEY (tenant_id, property_id, payment_id) REFERENCES payments (tenant_id, property_id, id), FOREIGN KEY (tenant_id, reverses_id) REFERENCES payment_allocations (tenant_id, id)
);
CREATE UNIQUE INDEX payment_alloc_once ON payment_allocations (tenant_id, payment_id, target_type, target_id) WHERE reverses_id IS NULL;
CREATE TABLE refunds (
  tenant_id uuid NOT NULL, id uuid NOT NULL DEFAULT gen_random_uuid(), payment_id uuid NOT NULL, amount_minor bigint NOT NULL CHECK (amount_minor > 0),
  status text NOT NULL DEFAULT 'requested' CHECK (status IN ('requested','approved','processing','completed','failed','rejected')), reason text NOT NULL,
  requested_by uuid NOT NULL REFERENCES users(id), approved_by uuid REFERENCES users(id), provider_refund_id text, idempotency_key text NOT NULL,
  created_at timestamptz NOT NULL DEFAULT now(), updated_at timestamptz NOT NULL DEFAULT now(), version int NOT NULL DEFAULT 1,
  PRIMARY KEY (tenant_id, id), UNIQUE (tenant_id, idempotency_key), UNIQUE (tenant_id, provider_refund_id), FOREIGN KEY (tenant_id, payment_id) REFERENCES payments (tenant_id, id),
  CHECK (approved_by IS NULL OR approved_by <> requested_by)
);
-- Refund ceiling enforced in the database (serialised by locking the payment row).
CREATE OR REPLACE FUNCTION app.check_refund_ceiling() RETURNS trigger LANGUAGE plpgsql AS $$
DECLARE pay_amt bigint; already bigint;
BEGIN
  IF NEW.status IN ('failed','rejected') THEN RETURN NEW; END IF;
  SELECT amount_minor INTO pay_amt FROM payments WHERE tenant_id = NEW.tenant_id AND id = NEW.payment_id FOR UPDATE;
  SELECT COALESCE(sum(amount_minor),0) INTO already FROM refunds
   WHERE tenant_id = NEW.tenant_id AND payment_id = NEW.payment_id AND status NOT IN ('failed','rejected') AND id <> NEW.id;
  IF already + NEW.amount_minor > pay_amt THEN RAISE EXCEPTION 'refund exceeds refundable balance' USING ERRCODE='23514'; END IF;
  RETURN NEW;
END $$;
CREATE TRIGGER refunds_ceiling BEFORE INSERT OR UPDATE OF amount_minor, status ON refunds FOR EACH ROW EXECUTE FUNCTION app.check_refund_ceiling();

CREATE TABLE cash_drawers (
  tenant_id uuid NOT NULL, id uuid NOT NULL DEFAULT gen_random_uuid(), property_id uuid NOT NULL, outlet_id uuid, code text NOT NULL, PRIMARY KEY (tenant_id, id), UNIQUE (tenant_id, property_id, code),
  FOREIGN KEY (tenant_id, property_id) REFERENCES properties (tenant_id, id)
);
CREATE TABLE cash_shifts (
  tenant_id uuid NOT NULL, id uuid NOT NULL DEFAULT gen_random_uuid(), drawer_id uuid NOT NULL, property_id uuid NOT NULL, cashier_user_id uuid NOT NULL REFERENCES users(id),
  status text NOT NULL DEFAULT 'open' CHECK (status IN ('open','closed')), opened_at timestamptz NOT NULL DEFAULT now(), opening_float_minor bigint NOT NULL CHECK (opening_float_minor >= 0),
  closed_at timestamptz, expected_minor bigint, counted_minor bigint, variance_minor bigint, variance_reason text, closed_by uuid REFERENCES users(id),
  PRIMARY KEY (tenant_id, id), UNIQUE (tenant_id, property_id, id), FOREIGN KEY (tenant_id, drawer_id) REFERENCES cash_drawers (tenant_id, id),
  CHECK (status = 'open' OR (counted_minor IS NOT NULL AND expected_minor IS NOT NULL AND variance_minor = counted_minor - expected_minor AND closed_at IS NOT NULL)),
  CHECK (variance_minor IS NULL OR variance_minor = 0 OR variance_reason IS NOT NULL)
);
CREATE UNIQUE INDEX one_open_shift_per_drawer ON cash_shifts (tenant_id, drawer_id) WHERE status = 'open';
CREATE OR REPLACE FUNCTION app.guard_closed_shift() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN IF OLD.status = 'closed' THEN RAISE EXCEPTION 'closed cash shift is immutable' USING ERRCODE='42501'; END IF; RETURN COALESCE(NEW, OLD); END $$;
CREATE TRIGGER cash_shifts_guard BEFORE UPDATE OR DELETE ON cash_shifts FOR EACH ROW EXECUTE FUNCTION app.guard_closed_shift();
CREATE TABLE cash_movements (
  tenant_id uuid NOT NULL, id uuid NOT NULL DEFAULT gen_random_uuid(), property_id uuid NOT NULL, shift_id uuid NOT NULL, kind text NOT NULL CHECK (kind IN ('tender_in','change_out','paid_in','paid_out','drop','refund_out')),
  amount_minor bigint NOT NULL CHECK (amount_minor > 0), payment_id uuid, reason text, created_by uuid NOT NULL REFERENCES users(id), created_at timestamptz NOT NULL DEFAULT now(),
  PRIMARY KEY (tenant_id, id), FOREIGN KEY (tenant_id, property_id, shift_id) REFERENCES cash_shifts (tenant_id, property_id, id), FOREIGN KEY (tenant_id, property_id, payment_id) REFERENCES payments (tenant_id, property_id, id)
);
CREATE TABLE settlement_lines (
  tenant_id uuid NOT NULL, id uuid NOT NULL DEFAULT gen_random_uuid(), provider text NOT NULL, provider_settlement_id text NOT NULL, provider_payment_id text, gross_minor bigint NOT NULL,
  fee_minor bigint NOT NULL DEFAULT 0 CHECK (fee_minor >= 0), tax_on_fee_minor bigint NOT NULL DEFAULT 0, net_minor bigint NOT NULL, settled_on date NOT NULL, matched_payment_id uuid,
  status text NOT NULL DEFAULT 'unmatched' CHECK (status IN ('unmatched','matched','exception')), PRIMARY KEY (tenant_id, id), UNIQUE (tenant_id, provider, provider_settlement_id, provider_payment_id),
  FOREIGN KEY (tenant_id, matched_payment_id) REFERENCES payments (tenant_id, id)
);
CREATE TABLE day_end_closes (
  tenant_id uuid NOT NULL, id uuid NOT NULL DEFAULT gen_random_uuid(), property_id uuid NOT NULL, outlet_id uuid, business_date date NOT NULL, status text NOT NULL CHECK (status IN ('closed','reopened')),
  closed_by uuid NOT NULL REFERENCES users(id), closed_at timestamptz NOT NULL DEFAULT now(), totals jsonb NOT NULL, PRIMARY KEY (tenant_id, id), FOREIGN KEY (tenant_id, property_id) REFERENCES properties (tenant_id, id)
);
CREATE UNIQUE INDEX one_close_per_day ON day_end_closes (tenant_id, property_id, coalesce(outlet_id,'00000000-0000-0000-0000-000000000000'), business_date) WHERE status = 'closed';

SELECT app.protect('tax_codes'); SELECT app.protect('invoice_series'); SELECT app.protect('invoices','property_id'); SELECT app.protect('invoice_lines','property_id');
SELECT app.protect('payment_provider_accounts'); SELECT app.protect('payment_intents','property_id'); SELECT app.protect('payments','property_id');
SELECT app.protect('payment_allocations','property_id', true); SELECT app.protect('refunds'); SELECT app.protect('cash_drawers','property_id'); SELECT app.protect('cash_shifts','property_id');
SELECT app.protect('cash_movements','property_id', true); SELECT app.protect('settlement_lines'); SELECT app.protect('day_end_closes','property_id');
SELECT app.versioned('invoices'); SELECT app.versioned('payment_intents'); SELECT app.versioned('payments'); SELECT app.versioned('refunds');
