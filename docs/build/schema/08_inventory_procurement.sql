-- PHASE 08 INVENTORY & PROCUREMENT. Stock = append-only ledger; balances move ONLY through the ledger trigger; negative stock is impossible.
\set ON_ERROR_STOP on
CREATE TABLE units_of_measure (tenant_id uuid NOT NULL, id uuid NOT NULL DEFAULT gen_random_uuid(), code text NOT NULL, name text NOT NULL, decimals int NOT NULL DEFAULT 3 CHECK (decimals BETWEEN 0 AND 4), PRIMARY KEY (tenant_id, id), UNIQUE (tenant_id, code));
CREATE TABLE suppliers (tenant_id uuid NOT NULL, id uuid NOT NULL DEFAULT gen_random_uuid(), name text NOT NULL, gstin text, phone text, email text, payment_terms_days int NOT NULL DEFAULT 0, status text NOT NULL DEFAULT 'active', PRIMARY KEY (tenant_id, id));
CREATE TABLE inventory_items (
  tenant_id uuid NOT NULL, id uuid NOT NULL DEFAULT gen_random_uuid(), sku text NOT NULL, name text NOT NULL, base_uom_id uuid NOT NULL, track_expiry boolean NOT NULL DEFAULT false, reorder_level numeric(14,4) NOT NULL DEFAULT 0 CHECK (reorder_level >= 0),
  status text NOT NULL DEFAULT 'active', version int NOT NULL DEFAULT 1, updated_at timestamptz NOT NULL DEFAULT now(), PRIMARY KEY (tenant_id, id), UNIQUE (tenant_id, sku), FOREIGN KEY (tenant_id, base_uom_id) REFERENCES units_of_measure (tenant_id, id)
);
CREATE TABLE unit_conversions (tenant_id uuid NOT NULL, item_id uuid, from_uom_id uuid NOT NULL, to_uom_id uuid NOT NULL, factor numeric(18,6) NOT NULL CHECK (factor > 0), PRIMARY KEY (tenant_id, from_uom_id, to_uom_id, item_id),
  FOREIGN KEY (tenant_id, from_uom_id) REFERENCES units_of_measure (tenant_id, id), FOREIGN KEY (tenant_id, to_uom_id) REFERENCES units_of_measure (tenant_id, id));
CREATE TABLE stock_locations (tenant_id uuid NOT NULL, id uuid NOT NULL DEFAULT gen_random_uuid(), property_id uuid NOT NULL, outlet_id uuid, code text NOT NULL, name text NOT NULL, PRIMARY KEY (tenant_id, id), UNIQUE (tenant_id, property_id, code), FOREIGN KEY (tenant_id, property_id) REFERENCES properties (tenant_id, id));
CREATE TABLE stock_batches (
  tenant_id uuid NOT NULL, id uuid NOT NULL DEFAULT gen_random_uuid(), item_id uuid NOT NULL, batch_no text NOT NULL, expiry_date date, received_on date NOT NULL, unit_cost_minor bigint NOT NULL DEFAULT 0 CHECK (unit_cost_minor >= 0),
  PRIMARY KEY (tenant_id, id), UNIQUE (tenant_id, item_id, batch_no), FOREIGN KEY (tenant_id, item_id) REFERENCES inventory_items (tenant_id, id)
);
CREATE TABLE inventory_ledger_entries (
  tenant_id uuid NOT NULL, id uuid NOT NULL DEFAULT gen_random_uuid(), property_id uuid NOT NULL, item_id uuid NOT NULL, location_id uuid NOT NULL, batch_id uuid,
  kind text NOT NULL CHECK (kind IN ('receipt','issue','consumption','adjustment','transfer_in','transfer_out','wastage','count_adjust','supplier_return','opening')),
  delta numeric(14,4) NOT NULL CHECK (delta <> 0), unit_cost_minor bigint, source_type text NOT NULL, source_id uuid, idempotency_key text NOT NULL, reason text, created_by uuid, created_at timestamptz NOT NULL DEFAULT now(),
  PRIMARY KEY (tenant_id, id), UNIQUE (tenant_id, idempotency_key), FOREIGN KEY (tenant_id, item_id) REFERENCES inventory_items (tenant_id, id), FOREIGN KEY (tenant_id, location_id) REFERENCES stock_locations (tenant_id, id),
  FOREIGN KEY (tenant_id, batch_id) REFERENCES stock_batches (tenant_id, id)
);
CREATE TABLE stock_balances (  -- derived cache; written only by trigger. CHECK blocks negative stock.
  tenant_id uuid NOT NULL, item_id uuid NOT NULL, location_id uuid NOT NULL, batch_key uuid NOT NULL DEFAULT '00000000-0000-0000-0000-000000000000', property_id uuid NOT NULL,
  qty_on_hand numeric(14,4) NOT NULL DEFAULT 0, updated_at timestamptz NOT NULL DEFAULT now(), PRIMARY KEY (tenant_id, item_id, location_id, batch_key),
  CONSTRAINT no_negative_stock CHECK (qty_on_hand >= 0), FOREIGN KEY (tenant_id, item_id) REFERENCES inventory_items (tenant_id, id), FOREIGN KEY (tenant_id, location_id) REFERENCES stock_locations (tenant_id, id)
);
CREATE OR REPLACE FUNCTION app.apply_ledger() RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path = public, pg_temp AS $$
BEGIN
  INSERT INTO stock_balances (tenant_id, item_id, location_id, batch_key, property_id, qty_on_hand)
  VALUES (NEW.tenant_id, NEW.item_id, NEW.location_id, COALESCE(NEW.batch_id,'00000000-0000-0000-0000-000000000000'), NEW.property_id, NEW.delta)
  ON CONFLICT (tenant_id, item_id, location_id, batch_key) DO UPDATE SET qty_on_hand = stock_balances.qty_on_hand + EXCLUDED.qty_on_hand, updated_at = now();
  RETURN NEW;
END $$;
CREATE TRIGGER ledger_apply AFTER INSERT ON inventory_ledger_entries FOR EACH ROW EXECUTE FUNCTION app.apply_ledger();
CREATE TABLE recipes (tenant_id uuid NOT NULL, id uuid NOT NULL DEFAULT gen_random_uuid(), name text NOT NULL, menu_item_id uuid, yield_qty numeric(12,3) NOT NULL DEFAULT 1 CHECK (yield_qty > 0), status text NOT NULL DEFAULT 'active', PRIMARY KEY (tenant_id, id), FOREIGN KEY (tenant_id, menu_item_id) REFERENCES menu_items (tenant_id, id));
CREATE TABLE recipe_versions (tenant_id uuid NOT NULL, id uuid NOT NULL DEFAULT gen_random_uuid(), recipe_id uuid NOT NULL, version_no int NOT NULL, effective_from date NOT NULL, PRIMARY KEY (tenant_id, id), UNIQUE (tenant_id, recipe_id, version_no), FOREIGN KEY (tenant_id, recipe_id) REFERENCES recipes (tenant_id, id));
CREATE TABLE recipe_ingredients (tenant_id uuid NOT NULL, recipe_version_id uuid NOT NULL, item_id uuid NOT NULL, qty numeric(14,4) NOT NULL CHECK (qty > 0), uom_id uuid NOT NULL, wastage_pct_bps int NOT NULL DEFAULT 0 CHECK (wastage_pct_bps BETWEEN 0 AND 10000),
  PRIMARY KEY (tenant_id, recipe_version_id, item_id), FOREIGN KEY (tenant_id, recipe_version_id) REFERENCES recipe_versions (tenant_id, id), FOREIGN KEY (tenant_id, item_id) REFERENCES inventory_items (tenant_id, id));
ALTER TABLE menu_items ADD CONSTRAINT menu_items_recipe_fk FOREIGN KEY (tenant_id, recipe_id) REFERENCES recipes (tenant_id, id);
CREATE TABLE purchase_requisitions (tenant_id uuid NOT NULL, id uuid NOT NULL DEFAULT gen_random_uuid(), property_id uuid NOT NULL, status text NOT NULL DEFAULT 'draft' CHECK (status IN ('draft','submitted','approved','rejected','converted')), requested_by uuid NOT NULL, approved_by uuid,
  created_at timestamptz NOT NULL DEFAULT now(), version int NOT NULL DEFAULT 1, updated_at timestamptz NOT NULL DEFAULT now(), PRIMARY KEY (tenant_id, id), CHECK (approved_by IS NULL OR approved_by <> requested_by), FOREIGN KEY (tenant_id, property_id) REFERENCES properties (tenant_id, id));
CREATE TABLE purchase_orders (
  tenant_id uuid NOT NULL, id uuid NOT NULL DEFAULT gen_random_uuid(), property_id uuid NOT NULL, supplier_id uuid NOT NULL, po_number text NOT NULL, status text NOT NULL DEFAULT 'draft' CHECK (status IN ('draft','approved','sent','partially_received','received','closed','cancelled')),
  total_minor bigint NOT NULL DEFAULT 0 CHECK (total_minor >= 0), approved_by uuid, created_by uuid NOT NULL, created_at timestamptz NOT NULL DEFAULT now(), version int NOT NULL DEFAULT 1, updated_at timestamptz NOT NULL DEFAULT now(),
  PRIMARY KEY (tenant_id, id), UNIQUE (tenant_id, po_number), CHECK (approved_by IS NULL OR approved_by <> created_by), FOREIGN KEY (tenant_id, supplier_id) REFERENCES suppliers (tenant_id, id), FOREIGN KEY (tenant_id, property_id) REFERENCES properties (tenant_id, id)
);
CREATE TABLE purchase_order_lines (tenant_id uuid NOT NULL, id uuid NOT NULL DEFAULT gen_random_uuid(), po_id uuid NOT NULL, item_id uuid NOT NULL, qty_ordered numeric(14,4) NOT NULL CHECK (qty_ordered > 0), unit_cost_minor bigint NOT NULL CHECK (unit_cost_minor >= 0), tax_code text,
  PRIMARY KEY (tenant_id, id), FOREIGN KEY (tenant_id, po_id) REFERENCES purchase_orders (tenant_id, id), FOREIGN KEY (tenant_id, item_id) REFERENCES inventory_items (tenant_id, id));
CREATE TABLE goods_receipts (tenant_id uuid NOT NULL, id uuid NOT NULL DEFAULT gen_random_uuid(), property_id uuid NOT NULL, po_id uuid NOT NULL, location_id uuid NOT NULL, supplier_invoice_no text, received_by uuid NOT NULL, received_at timestamptz NOT NULL DEFAULT now(),
  status text NOT NULL DEFAULT 'posted' CHECK (status IN ('draft','posted')), idempotency_key text NOT NULL, PRIMARY KEY (tenant_id, id), UNIQUE (tenant_id, idempotency_key), FOREIGN KEY (tenant_id, po_id) REFERENCES purchase_orders (tenant_id, id), FOREIGN KEY (tenant_id, location_id) REFERENCES stock_locations (tenant_id, id));
CREATE TABLE goods_receipt_lines (tenant_id uuid NOT NULL, id uuid NOT NULL DEFAULT gen_random_uuid(), grn_id uuid NOT NULL, po_line_id uuid NOT NULL, qty_received numeric(14,4) NOT NULL CHECK (qty_received >= 0), qty_rejected numeric(14,4) NOT NULL DEFAULT 0 CHECK (qty_rejected >= 0),
  batch_no text, expiry_date date, PRIMARY KEY (tenant_id, id), FOREIGN KEY (tenant_id, grn_id) REFERENCES goods_receipts (tenant_id, id), FOREIGN KEY (tenant_id, po_line_id) REFERENCES purchase_order_lines (tenant_id, id));
CREATE TABLE stock_transfers (tenant_id uuid NOT NULL, id uuid NOT NULL DEFAULT gen_random_uuid(), from_location_id uuid NOT NULL, to_location_id uuid NOT NULL, status text NOT NULL DEFAULT 'draft' CHECK (status IN ('draft','in_transit','received','cancelled')), idempotency_key text NOT NULL,
  PRIMARY KEY (tenant_id, id), UNIQUE (tenant_id, idempotency_key), CHECK (from_location_id <> to_location_id), FOREIGN KEY (tenant_id, from_location_id) REFERENCES stock_locations (tenant_id, id), FOREIGN KEY (tenant_id, to_location_id) REFERENCES stock_locations (tenant_id, id));
CREATE TABLE stock_counts (tenant_id uuid NOT NULL, id uuid NOT NULL DEFAULT gen_random_uuid(), location_id uuid NOT NULL, status text NOT NULL DEFAULT 'open' CHECK (status IN ('open','submitted','approved')), counted_by uuid, approved_by uuid, version int NOT NULL DEFAULT 1, updated_at timestamptz NOT NULL DEFAULT now(),
  PRIMARY KEY (tenant_id, id), FOREIGN KEY (tenant_id, location_id) REFERENCES stock_locations (tenant_id, id));
CREATE TABLE stock_count_lines (tenant_id uuid NOT NULL, count_id uuid NOT NULL, item_id uuid NOT NULL, system_qty numeric(14,4) NOT NULL, counted_qty numeric(14,4) NOT NULL CHECK (counted_qty >= 0), PRIMARY KEY (tenant_id, count_id, item_id),
  FOREIGN KEY (tenant_id, count_id) REFERENCES stock_counts (tenant_id, id), FOREIGN KEY (tenant_id, item_id) REFERENCES inventory_items (tenant_id, id));
CREATE TABLE wastage_records (tenant_id uuid NOT NULL, id uuid NOT NULL DEFAULT gen_random_uuid(), property_id uuid NOT NULL, item_id uuid NOT NULL, location_id uuid NOT NULL, qty numeric(14,4) NOT NULL CHECK (qty > 0), reason text NOT NULL, recorded_by uuid NOT NULL, at timestamptz NOT NULL DEFAULT now(),
  PRIMARY KEY (tenant_id, id), FOREIGN KEY (tenant_id, item_id) REFERENCES inventory_items (tenant_id, id), FOREIGN KEY (tenant_id, location_id) REFERENCES stock_locations (tenant_id, id));
SELECT app.protect('units_of_measure'); SELECT app.protect('suppliers'); SELECT app.protect('inventory_items'); SELECT app.protect('unit_conversions'); SELECT app.protect('stock_locations','property_id'); SELECT app.protect('stock_batches');
SELECT app.protect('inventory_ledger_entries','property_id', true); SELECT app.protect('stock_balances','property_id');
REVOKE INSERT, UPDATE, DELETE ON stock_balances FROM hos_app;   -- only the SECURITY DEFINER ledger trigger writes balances
CREATE POLICY ledger_trigger_writes ON stock_balances FOR ALL TO hos_owner USING (tenant_id = app.tenant_id()) WITH CHECK (tenant_id = app.tenant_id());  -- FORCE RLS applies to the definer too
SELECT app.protect('recipes'); SELECT app.protect('recipe_versions'); SELECT app.protect('recipe_ingredients'); SELECT app.protect('purchase_requisitions','property_id'); SELECT app.protect('purchase_orders','property_id');
SELECT app.protect('purchase_order_lines'); SELECT app.protect('goods_receipts','property_id'); SELECT app.protect('goods_receipt_lines'); SELECT app.protect('stock_transfers'); SELECT app.protect('stock_counts'); SELECT app.protect('stock_count_lines');
SELECT app.protect('wastage_records','property_id'); SELECT app.versioned('inventory_items'); SELECT app.versioned('purchase_requisitions'); SELECT app.versioned('purchase_orders'); SELECT app.versioned('stock_counts');
