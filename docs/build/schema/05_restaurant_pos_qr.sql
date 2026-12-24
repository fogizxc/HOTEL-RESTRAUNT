-- PHASE 05 RESTAURANT POS + QR: floors/tables, table reservations, sessions, menu, orders, bills/splits, QR.
\set ON_ERROR_STOP on
CREATE TABLE floors (
  tenant_id uuid NOT NULL, id uuid NOT NULL DEFAULT gen_random_uuid(), property_id uuid NOT NULL, outlet_id uuid NOT NULL, name text NOT NULL, layout jsonb NOT NULL DEFAULT '{}',
  PRIMARY KEY (tenant_id, id), UNIQUE (tenant_id, outlet_id, id), FOREIGN KEY (tenant_id, property_id, outlet_id) REFERENCES outlets (tenant_id, property_id, id)
);
CREATE TABLE dining_tables (
  tenant_id uuid NOT NULL, id uuid NOT NULL DEFAULT gen_random_uuid(), property_id uuid NOT NULL, outlet_id uuid NOT NULL, floor_id uuid, code text NOT NULL, seats int NOT NULL CHECK (seats > 0),
  status text NOT NULL DEFAULT 'active' CHECK (status IN ('active','inactive')), version int NOT NULL DEFAULT 1, updated_at timestamptz NOT NULL DEFAULT now(),
  PRIMARY KEY (tenant_id, id), UNIQUE (tenant_id, outlet_id, id), UNIQUE (tenant_id, outlet_id, code), FOREIGN KEY (tenant_id, property_id, outlet_id) REFERENCES outlets (tenant_id, property_id, id),
  FOREIGN KEY (tenant_id, outlet_id, floor_id) REFERENCES floors (tenant_id, outlet_id, id)
);
-- Table reservations: a table can't be promised twice for overlapping time.
CREATE TABLE table_reservations (
  tenant_id uuid NOT NULL, id uuid NOT NULL DEFAULT gen_random_uuid(), property_id uuid NOT NULL, outlet_id uuid NOT NULL, table_id uuid NOT NULL, customer_id uuid, party_size int NOT NULL CHECK (party_size > 0),
  during tstzrange NOT NULL CHECK (NOT isempty(during)), status text NOT NULL DEFAULT 'booked' CHECK (status IN ('booked','seated','completed','cancelled','no_show')), notes text,
  created_at timestamptz NOT NULL DEFAULT now(), updated_at timestamptz NOT NULL DEFAULT now(), version int NOT NULL DEFAULT 1, PRIMARY KEY (tenant_id, id),
  FOREIGN KEY (tenant_id, outlet_id, table_id) REFERENCES dining_tables (tenant_id, outlet_id, id), FOREIGN KEY (tenant_id, customer_id) REFERENCES customer_profiles (tenant_id, id),
  CONSTRAINT no_table_double_booking EXCLUDE USING gist (tenant_id WITH =, table_id WITH =, during WITH &&) WHERE (status IN ('booked','seated'))
);
CREATE TABLE table_sessions (
  tenant_id uuid NOT NULL, id uuid NOT NULL DEFAULT gen_random_uuid(), property_id uuid NOT NULL, outlet_id uuid NOT NULL, table_id uuid NOT NULL, status text NOT NULL DEFAULT 'active' CHECK (status IN ('active','closed')),
  opened_at timestamptz NOT NULL DEFAULT now(), closed_at timestamptz, opened_by uuid, guest_count int, version int NOT NULL DEFAULT 1, updated_at timestamptz NOT NULL DEFAULT now(),
  PRIMARY KEY (tenant_id, id), UNIQUE (tenant_id, outlet_id, id), FOREIGN KEY (tenant_id, outlet_id, table_id) REFERENCES dining_tables (tenant_id, outlet_id, id), CHECK ((status='closed') = (closed_at IS NOT NULL))
);
CREATE UNIQUE INDEX one_active_session_per_table ON table_sessions (tenant_id, table_id) WHERE status = 'active';
CREATE TABLE menu_categories (
  tenant_id uuid NOT NULL, id uuid NOT NULL DEFAULT gen_random_uuid(), outlet_id uuid NOT NULL, name text NOT NULL, sort_order int NOT NULL DEFAULT 0, station_hint text, status text NOT NULL DEFAULT 'active',
  PRIMARY KEY (tenant_id, id), FOREIGN KEY (tenant_id, outlet_id) REFERENCES outlets (tenant_id, id)
);
CREATE TABLE menu_items (
  tenant_id uuid NOT NULL, id uuid NOT NULL DEFAULT gen_random_uuid(), outlet_id uuid NOT NULL, category_id uuid, name text NOT NULL, description text, base_price_minor bigint NOT NULL CHECK (base_price_minor >= 0),
  tax_code text NOT NULL, veg_type text CHECK (veg_type IN ('veg','non_veg','egg','vegan')), allergens text[] NOT NULL DEFAULT '{}', status text NOT NULL DEFAULT 'active' CHECK (status IN ('active','hidden','retired')),
  recipe_id uuid, version int NOT NULL DEFAULT 1, updated_at timestamptz NOT NULL DEFAULT now(), PRIMARY KEY (tenant_id, id), FOREIGN KEY (tenant_id, outlet_id) REFERENCES outlets (tenant_id, id), FOREIGN KEY (tenant_id, category_id) REFERENCES menu_categories (tenant_id, id)
);
CREATE TABLE menu_item_variants (
  tenant_id uuid NOT NULL, id uuid NOT NULL DEFAULT gen_random_uuid(), item_id uuid NOT NULL, name text NOT NULL, price_minor bigint NOT NULL CHECK (price_minor >= 0), PRIMARY KEY (tenant_id, id), FOREIGN KEY (tenant_id, item_id) REFERENCES menu_items (tenant_id, id)
);
CREATE TABLE modifier_groups (
  tenant_id uuid NOT NULL, id uuid NOT NULL DEFAULT gen_random_uuid(), outlet_id uuid NOT NULL, name text NOT NULL, min_select int NOT NULL DEFAULT 0, max_select int NOT NULL DEFAULT 1, PRIMARY KEY (tenant_id, id), CHECK (max_select >= min_select),
  FOREIGN KEY (tenant_id, outlet_id) REFERENCES outlets (tenant_id, id)
);
CREATE TABLE modifier_options (
  tenant_id uuid NOT NULL, id uuid NOT NULL DEFAULT gen_random_uuid(), group_id uuid NOT NULL, name text NOT NULL, price_minor bigint NOT NULL DEFAULT 0 CHECK (price_minor >= 0), PRIMARY KEY (tenant_id, id), FOREIGN KEY (tenant_id, group_id) REFERENCES modifier_groups (tenant_id, id)
);
CREATE TABLE menu_item_modifier_groups (
  tenant_id uuid NOT NULL, item_id uuid NOT NULL, group_id uuid NOT NULL, PRIMARY KEY (tenant_id, item_id, group_id), FOREIGN KEY (tenant_id, item_id) REFERENCES menu_items (tenant_id, id), FOREIGN KEY (tenant_id, group_id) REFERENCES modifier_groups (tenant_id, id)
);
CREATE TABLE outlet_item_availability (
  tenant_id uuid NOT NULL, item_id uuid NOT NULL, available boolean NOT NULL DEFAULT true, reason text, updated_at timestamptz NOT NULL DEFAULT now(), PRIMARY KEY (tenant_id, item_id), FOREIGN KEY (tenant_id, item_id) REFERENCES menu_items (tenant_id, id)
);
CREATE TABLE orders (
  tenant_id uuid NOT NULL, id uuid NOT NULL DEFAULT gen_random_uuid(), property_id uuid NOT NULL, outlet_id uuid NOT NULL, channel text NOT NULL CHECK (channel IN ('pos','table_qr','room_qr','room_service','takeaway','delivery','phone')),
  table_session_id uuid, stay_id uuid, customer_id uuid, guest_label text, status text NOT NULL DEFAULT 'placed' CHECK (status IN ('draft','placed','accepted','in_preparation','ready','served','completed','rejected','cancelled')),
  currency char(3) NOT NULL DEFAULT 'INR', subtotal_minor bigint NOT NULL CHECK (subtotal_minor >= 0), discount_minor bigint NOT NULL DEFAULT 0 CHECK (discount_minor >= 0), tax_minor bigint NOT NULL DEFAULT 0 CHECK (tax_minor >= 0),
  total_minor bigint NOT NULL CHECK (total_minor >= 0), idempotency_key text NOT NULL, placed_by uuid, created_at timestamptz NOT NULL DEFAULT now(), updated_at timestamptz NOT NULL DEFAULT now(), version int NOT NULL DEFAULT 1,
  PRIMARY KEY (tenant_id, id), UNIQUE (tenant_id, outlet_id, id), UNIQUE (tenant_id, idempotency_key), FOREIGN KEY (tenant_id, property_id, outlet_id) REFERENCES outlets (tenant_id, property_id, id),
  FOREIGN KEY (tenant_id, outlet_id, table_session_id) REFERENCES table_sessions (tenant_id, outlet_id, id), FOREIGN KEY (tenant_id, property_id, stay_id) REFERENCES stays (tenant_id, property_id, id),
  FOREIGN KEY (tenant_id, customer_id) REFERENCES customer_profiles (tenant_id, id), CHECK (channel <> 'room_qr' OR stay_id IS NOT NULL)
);
CREATE TABLE order_items (  -- immutable snapshot of what was sold
  tenant_id uuid NOT NULL, id uuid NOT NULL DEFAULT gen_random_uuid(), order_id uuid NOT NULL, outlet_id uuid NOT NULL, item_id uuid NOT NULL, item_name text NOT NULL, variant_name text, modifiers jsonb NOT NULL DEFAULT '[]',
  quantity int NOT NULL CHECK (quantity > 0), unit_price_minor bigint NOT NULL CHECK (unit_price_minor >= 0), line_discount_minor bigint NOT NULL DEFAULT 0 CHECK (line_discount_minor >= 0),
  tax_code text NOT NULL, tax_rate_bps int NOT NULL CHECK (tax_rate_bps >= 0), line_total_minor bigint NOT NULL CHECK (line_total_minor >= 0), station_code text, status text NOT NULL DEFAULT 'active' CHECK (status IN ('active','void')),
  void_reason text, notes text, PRIMARY KEY (tenant_id, id), FOREIGN KEY (tenant_id, outlet_id, order_id) REFERENCES orders (tenant_id, outlet_id, id), FOREIGN KEY (tenant_id, item_id) REFERENCES menu_items (tenant_id, id)
);
CREATE TABLE bills (
  tenant_id uuid NOT NULL, id uuid NOT NULL DEFAULT gen_random_uuid(), property_id uuid NOT NULL, outlet_id uuid NOT NULL, table_session_id uuid, order_id uuid, parent_bill_id uuid, kind text NOT NULL DEFAULT 'standard' CHECK (kind IN ('standard','split_child','merged')),
  status text NOT NULL DEFAULT 'open' CHECK (status IN ('open','settled','void')), subtotal_minor bigint NOT NULL DEFAULT 0 CHECK (subtotal_minor >= 0), discount_minor bigint NOT NULL DEFAULT 0 CHECK (discount_minor >= 0),
  service_charge_minor bigint NOT NULL DEFAULT 0 CHECK (service_charge_minor >= 0), tax_minor bigint NOT NULL DEFAULT 0 CHECK (tax_minor >= 0), tip_minor bigint NOT NULL DEFAULT 0 CHECK (tip_minor >= 0),
  round_off_minor bigint NOT NULL DEFAULT 0, total_minor bigint NOT NULL DEFAULT 0 CHECK (total_minor >= 0), invoice_id uuid, created_at timestamptz NOT NULL DEFAULT now(), updated_at timestamptz NOT NULL DEFAULT now(), version int NOT NULL DEFAULT 1,
  PRIMARY KEY (tenant_id, id), UNIQUE (tenant_id, property_id, id), FOREIGN KEY (tenant_id, property_id, outlet_id) REFERENCES outlets (tenant_id, property_id, id), FOREIGN KEY (tenant_id, outlet_id, table_session_id) REFERENCES table_sessions (tenant_id, outlet_id, id),
  FOREIGN KEY (tenant_id, outlet_id, order_id) REFERENCES orders (tenant_id, outlet_id, id), FOREIGN KEY (tenant_id, parent_bill_id) REFERENCES bills (tenant_id, id), FOREIGN KEY (tenant_id, invoice_id) REFERENCES invoices (tenant_id, id),
  CHECK (total_minor = subtotal_minor - discount_minor + service_charge_minor + tax_minor + tip_minor + round_off_minor)
);
-- Split allocation: amounts per order line across live bills may never exceed the line total (no double allocation).
CREATE TABLE bill_items (
  tenant_id uuid NOT NULL, id uuid NOT NULL DEFAULT gen_random_uuid(), property_id uuid NOT NULL, bill_id uuid NOT NULL, order_item_id uuid NOT NULL, amount_minor bigint NOT NULL CHECK (amount_minor > 0),
  PRIMARY KEY (tenant_id, id), UNIQUE (tenant_id, bill_id, order_item_id), FOREIGN KEY (tenant_id, property_id, bill_id) REFERENCES bills (tenant_id, property_id, id), FOREIGN KEY (tenant_id, order_item_id) REFERENCES order_items (tenant_id, id)
);
CREATE OR REPLACE FUNCTION app.check_bill_allocation() RETURNS trigger LANGUAGE plpgsql AS $$
DECLARE line_total bigint; allocated bigint;
BEGIN
  SELECT line_total_minor INTO line_total FROM order_items WHERE tenant_id = NEW.tenant_id AND id = NEW.order_item_id FOR UPDATE;
  SELECT COALESCE(sum(bi.amount_minor),0) INTO allocated FROM bill_items bi JOIN bills b ON b.tenant_id = bi.tenant_id AND b.id = bi.bill_id
   WHERE bi.tenant_id = NEW.tenant_id AND bi.order_item_id = NEW.order_item_id AND b.status <> 'void' AND bi.id <> NEW.id;
  IF allocated + NEW.amount_minor > line_total THEN RAISE EXCEPTION 'bill allocation exceeds order line total' USING ERRCODE='23514'; END IF;
  RETURN NEW;
END $$;
CREATE TRIGGER bill_items_alloc BEFORE INSERT OR UPDATE OF amount_minor ON bill_items FOR EACH ROW EXECUTE FUNCTION app.check_bill_allocation();
CREATE TABLE qr_destinations (
  tenant_id uuid NOT NULL, id uuid NOT NULL DEFAULT gen_random_uuid(), property_id uuid NOT NULL, outlet_id uuid, destination_type text NOT NULL CHECK (destination_type IN ('TABLE','ROOM')), table_id uuid, room_id uuid,
  display_label text NOT NULL, status text NOT NULL DEFAULT 'active' CHECK (status IN ('active','disabled')), PRIMARY KEY (tenant_id, id),
  FOREIGN KEY (tenant_id, property_id) REFERENCES properties (tenant_id, id), FOREIGN KEY (tenant_id, property_id, room_id) REFERENCES rooms (tenant_id, property_id, id),
  CHECK ((destination_type='TABLE' AND table_id IS NOT NULL AND room_id IS NULL AND outlet_id IS NOT NULL) OR (destination_type='ROOM' AND room_id IS NOT NULL AND table_id IS NULL)),
  FOREIGN KEY (tenant_id, outlet_id, table_id) REFERENCES dining_tables (tenant_id, outlet_id, id)
);
CREATE TABLE qr_tokens (  -- raw token shown once at issue; only SHA-256 stored
  tenant_id uuid NOT NULL, id uuid NOT NULL DEFAULT gen_random_uuid(), destination_id uuid NOT NULL, token_hash bytea NOT NULL UNIQUE, token_version int NOT NULL DEFAULT 1,
  status text NOT NULL DEFAULT 'active' CHECK (status IN ('active','revoked','expired')), issued_at timestamptz NOT NULL DEFAULT now(), expires_at timestamptz, revoked_at timestamptz, rotated_from_id uuid,
  PRIMARY KEY (tenant_id, id), FOREIGN KEY (tenant_id, destination_id) REFERENCES qr_destinations (tenant_id, id)
);
CREATE UNIQUE INDEX one_active_token_per_destination ON qr_tokens (tenant_id, destination_id) WHERE status = 'active';
CREATE TABLE qr_scan_events (
  tenant_id uuid NOT NULL, id uuid NOT NULL DEFAULT gen_random_uuid(), token_id uuid NOT NULL, scanned_at timestamptz NOT NULL DEFAULT now(), outcome text NOT NULL, device_class text, PRIMARY KEY (tenant_id, id),
  FOREIGN KEY (tenant_id, token_id) REFERENCES qr_tokens (tenant_id, id)
);
CREATE TABLE qr_sessions (  -- opaque guest capability; NOT authentication of a person
  tenant_id uuid NOT NULL, id uuid NOT NULL DEFAULT gen_random_uuid(), destination_id uuid NOT NULL, table_session_id uuid, stay_id uuid, customer_id uuid, capability_hash bytea NOT NULL UNIQUE,
  status text NOT NULL DEFAULT 'active' CHECK (status IN ('active','expired','revoked')), verified_for_folio boolean NOT NULL DEFAULT false, expires_at timestamptz NOT NULL, created_at timestamptz NOT NULL DEFAULT now(),
  PRIMARY KEY (tenant_id, id), FOREIGN KEY (tenant_id, destination_id) REFERENCES qr_destinations (tenant_id, id), FOREIGN KEY (tenant_id, customer_id) REFERENCES customer_profiles (tenant_id, id)
);
ALTER TABLE orders ADD COLUMN qr_session_id uuid, ADD CONSTRAINT orders_qr_fk FOREIGN KEY (tenant_id, qr_session_id) REFERENCES qr_sessions (tenant_id, id);
SELECT app.protect('floors','property_id'); SELECT app.protect('dining_tables','property_id'); SELECT app.protect('table_reservations','property_id'); SELECT app.protect('table_sessions','property_id');
SELECT app.protect('menu_categories'); SELECT app.protect('menu_items'); SELECT app.protect('menu_item_variants'); SELECT app.protect('modifier_groups'); SELECT app.protect('modifier_options');
SELECT app.protect('menu_item_modifier_groups'); SELECT app.protect('outlet_item_availability'); SELECT app.protect('orders','property_id'); SELECT app.protect('order_items'); SELECT app.protect('bills','property_id');
SELECT app.protect('bill_items','property_id'); SELECT app.protect('qr_destinations','property_id'); SELECT app.protect('qr_tokens'); SELECT app.protect('qr_scan_events', NULL, true); SELECT app.protect('qr_sessions');
SELECT app.versioned('dining_tables'); SELECT app.versioned('table_reservations'); SELECT app.versioned('table_sessions'); SELECT app.versioned('menu_items'); SELECT app.versioned('orders'); SELECT app.versioned('bills');
