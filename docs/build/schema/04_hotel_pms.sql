-- PHASE 04 HOTEL PMS: rooms, rates, inventory, reservations, allocations, stays, folios, group blocks, documents, night audit.
\set ON_ERROR_STOP on
CREATE TABLE customer_profiles (  -- canonical guest/customer record (CRM extends in phase 10)
  tenant_id uuid NOT NULL REFERENCES tenants(id), id uuid NOT NULL DEFAULT gen_random_uuid(), full_name text NOT NULL, email text, phone text,
  phone_verified_at timestamptz, email_verified_at timestamptz, created_at timestamptz NOT NULL DEFAULT now(), updated_at timestamptz NOT NULL DEFAULT now(), version int NOT NULL DEFAULT 1,
  PRIMARY KEY (tenant_id, id)
);
CREATE INDEX customer_phone_idx ON customer_profiles (tenant_id, phone); CREATE INDEX customer_email_idx ON customer_profiles (tenant_id, lower(email));
CREATE TABLE room_types (
  tenant_id uuid NOT NULL, id uuid NOT NULL DEFAULT gen_random_uuid(), property_id uuid NOT NULL, code text NOT NULL, name text NOT NULL, max_adults int NOT NULL CHECK (max_adults > 0), max_children int NOT NULL DEFAULT 0,
  amenities jsonb NOT NULL DEFAULT '[]', status text NOT NULL DEFAULT 'active', version int NOT NULL DEFAULT 1, updated_at timestamptz NOT NULL DEFAULT now(),
  PRIMARY KEY (tenant_id, id), UNIQUE (tenant_id, property_id, id), UNIQUE (tenant_id, property_id, code), FOREIGN KEY (tenant_id, property_id) REFERENCES properties (tenant_id, id)
);
CREATE TABLE rooms (
  tenant_id uuid NOT NULL, id uuid NOT NULL DEFAULT gen_random_uuid(), property_id uuid NOT NULL, room_type_id uuid NOT NULL, room_number text NOT NULL, floor text,
  occupancy text NOT NULL DEFAULT 'vacant' CHECK (occupancy IN ('vacant','occupied')),
  condition text NOT NULL DEFAULT 'dirty' CHECK (condition IN ('clean','dirty','inspected','maintenance','out_of_order')),
  status text NOT NULL DEFAULT 'active' CHECK (status IN ('active','retired')), version int NOT NULL DEFAULT 1, updated_at timestamptz NOT NULL DEFAULT now(),
  PRIMARY KEY (tenant_id, id), UNIQUE (tenant_id, property_id, id), UNIQUE (tenant_id, property_id, room_number),
  FOREIGN KEY (tenant_id, property_id, room_type_id) REFERENCES room_types (tenant_id, property_id, id)
);
CREATE TABLE rate_plans (
  tenant_id uuid NOT NULL, id uuid NOT NULL DEFAULT gen_random_uuid(), property_id uuid NOT NULL, code text NOT NULL, name text NOT NULL, meal_plan text NOT NULL DEFAULT 'EP' CHECK (meal_plan IN ('EP','CP','MAP','AP')),
  deposit_bps int NOT NULL DEFAULT 0 CHECK (deposit_bps BETWEEN 0 AND 10000), free_cancel_hours int NOT NULL DEFAULT 0 CHECK (free_cancel_hours >= 0),
  late_cancel_penalty_bps int NOT NULL DEFAULT 0 CHECK (late_cancel_penalty_bps BETWEEN 0 AND 10000), no_show_penalty_bps int NOT NULL DEFAULT 10000 CHECK (no_show_penalty_bps BETWEEN 0 AND 10000),
  status text NOT NULL DEFAULT 'active', version int NOT NULL DEFAULT 1, updated_at timestamptz NOT NULL DEFAULT now(),
  PRIMARY KEY (tenant_id, id), UNIQUE (tenant_id, property_id, id), UNIQUE (tenant_id, property_id, code), FOREIGN KEY (tenant_id, property_id) REFERENCES properties (tenant_id, id)
);
CREATE TABLE room_rates (
  tenant_id uuid NOT NULL, property_id uuid NOT NULL, rate_plan_id uuid NOT NULL, room_type_id uuid NOT NULL, rate_date date NOT NULL, price_minor bigint NOT NULL CHECK (price_minor >= 0),
  min_stay int NOT NULL DEFAULT 1 CHECK (min_stay >= 1), max_stay int, closed boolean NOT NULL DEFAULT false,
  PRIMARY KEY (tenant_id, rate_plan_id, room_type_id, rate_date), FOREIGN KEY (tenant_id, property_id, rate_plan_id) REFERENCES rate_plans (tenant_id, property_id, id),
  FOREIGN KEY (tenant_id, property_id, room_type_id) REFERENCES room_types (tenant_id, property_id, id)
);
-- Sellable inventory per room type per night. The CHECK is the overbooking guard; overbook_limit defaults to 0 (overbooking OFF).
CREATE TABLE room_type_inventory (
  tenant_id uuid NOT NULL, property_id uuid NOT NULL, room_type_id uuid NOT NULL, inv_date date NOT NULL, total int NOT NULL CHECK (total >= 0),
  sold int NOT NULL DEFAULT 0 CHECK (sold >= 0), held int NOT NULL DEFAULT 0 CHECK (held >= 0), overbook_limit int NOT NULL DEFAULT 0 CHECK (overbook_limit >= 0),
  PRIMARY KEY (tenant_id, room_type_id, inv_date), FOREIGN KEY (tenant_id, property_id, room_type_id) REFERENCES room_types (tenant_id, property_id, id),
  CONSTRAINT no_overbooking CHECK (sold + held <= total + overbook_limit)
);
CREATE TABLE group_blocks (
  tenant_id uuid NOT NULL, id uuid NOT NULL DEFAULT gen_random_uuid(), property_id uuid NOT NULL, code text NOT NULL, name text NOT NULL, contact_customer_id uuid, start_date date NOT NULL, end_date date NOT NULL,
  cutoff_date date NOT NULL, status text NOT NULL DEFAULT 'tentative' CHECK (status IN ('tentative','definite','released','cancelled')), version int NOT NULL DEFAULT 1, updated_at timestamptz NOT NULL DEFAULT now(),
  PRIMARY KEY (tenant_id, id), UNIQUE (tenant_id, property_id, code), CHECK (end_date > start_date AND cutoff_date <= start_date),
  FOREIGN KEY (tenant_id, property_id) REFERENCES properties (tenant_id, id), FOREIGN KEY (tenant_id, contact_customer_id) REFERENCES customer_profiles (tenant_id, id)
);
CREATE TABLE group_block_rooms (
  tenant_id uuid NOT NULL, block_id uuid NOT NULL, room_type_id uuid NOT NULL, rooms_blocked int NOT NULL CHECK (rooms_blocked > 0), rooms_picked_up int NOT NULL DEFAULT 0 CHECK (rooms_picked_up >= 0),
  PRIMARY KEY (tenant_id, block_id, room_type_id), CHECK (rooms_picked_up <= rooms_blocked), FOREIGN KEY (tenant_id, block_id) REFERENCES group_blocks (tenant_id, id), FOREIGN KEY (tenant_id, room_type_id) REFERENCES room_types (tenant_id, id)
);
CREATE TABLE reservations (
  tenant_id uuid NOT NULL, id uuid NOT NULL DEFAULT gen_random_uuid(), property_id uuid NOT NULL, reference text NOT NULL, customer_id uuid, group_block_id uuid, rate_plan_id uuid,
  status text NOT NULL CHECK (status IN ('inquiry','quoted','pending_payment','confirmed','checked_in','checked_out','cancelled','no_show','expired')),
  arrival_date date NOT NULL, departure_date date NOT NULL, adults int NOT NULL CHECK (adults > 0), children int NOT NULL DEFAULT 0, source text NOT NULL DEFAULT 'direct',
  currency char(3) NOT NULL DEFAULT 'INR', total_minor bigint NOT NULL DEFAULT 0 CHECK (total_minor >= 0), deposit_required_minor bigint NOT NULL DEFAULT 0 CHECK (deposit_required_minor >= 0),
  policy_snapshot jsonb NOT NULL DEFAULT '{}', quote_expires_at timestamptz, cancelled_at timestamptz, cancel_reason text, created_at timestamptz NOT NULL DEFAULT now(), updated_at timestamptz NOT NULL DEFAULT now(), version int NOT NULL DEFAULT 1,
  PRIMARY KEY (tenant_id, id), UNIQUE (tenant_id, property_id, id), UNIQUE (tenant_id, reference), CHECK (departure_date > arrival_date),
  FOREIGN KEY (tenant_id, property_id) REFERENCES properties (tenant_id, id), FOREIGN KEY (tenant_id, customer_id) REFERENCES customer_profiles (tenant_id, id),
  FOREIGN KEY (tenant_id, group_block_id) REFERENCES group_blocks (tenant_id, id), FOREIGN KEY (tenant_id, property_id, rate_plan_id) REFERENCES rate_plans (tenant_id, property_id, id)
);
CREATE INDEX reservations_arrivals ON reservations (tenant_id, property_id, arrival_date, status);
CREATE TABLE reservation_status_history (
  tenant_id uuid NOT NULL, id uuid NOT NULL DEFAULT gen_random_uuid(), property_id uuid NOT NULL, reservation_id uuid NOT NULL, from_status text, to_status text NOT NULL, actor_user_id uuid, reason text, at timestamptz NOT NULL DEFAULT now(),
  PRIMARY KEY (tenant_id, id), FOREIGN KEY (tenant_id, property_id, reservation_id) REFERENCES reservations (tenant_id, property_id, id)
);
-- Concrete room occupancy + blocks. THE double-booking guard: no two live allocations of one room may overlap.
CREATE TABLE room_allocations (
  tenant_id uuid NOT NULL, id uuid NOT NULL DEFAULT gen_random_uuid(), property_id uuid NOT NULL, room_id uuid NOT NULL, during daterange NOT NULL CHECK (NOT isempty(during)),
  kind text NOT NULL CHECK (kind IN ('reservation','stay','block')), ref_id uuid, reason text, created_at timestamptz NOT NULL DEFAULT now(),
  PRIMARY KEY (tenant_id, id), FOREIGN KEY (tenant_id, property_id, room_id) REFERENCES rooms (tenant_id, property_id, id),
  CONSTRAINT no_room_double_booking EXCLUDE USING gist (tenant_id WITH =, room_id WITH =, during WITH &&)
);
CREATE TABLE reservation_rooms (
  tenant_id uuid NOT NULL, id uuid NOT NULL DEFAULT gen_random_uuid(), property_id uuid NOT NULL, reservation_id uuid NOT NULL, room_type_id uuid NOT NULL, room_id uuid, allocation_id uuid,
  adults int NOT NULL CHECK (adults > 0), rate_snapshot jsonb NOT NULL, total_minor bigint NOT NULL CHECK (total_minor >= 0), active boolean NOT NULL DEFAULT true,
  PRIMARY KEY (tenant_id, id), FOREIGN KEY (tenant_id, property_id, reservation_id) REFERENCES reservations (tenant_id, property_id, id), FOREIGN KEY (tenant_id, property_id, room_type_id) REFERENCES room_types (tenant_id, property_id, id),
  FOREIGN KEY (tenant_id, property_id, room_id) REFERENCES rooms (tenant_id, property_id, id), FOREIGN KEY (tenant_id, allocation_id) REFERENCES room_allocations (tenant_id, id)
);
CREATE TABLE stays (
  tenant_id uuid NOT NULL, id uuid NOT NULL DEFAULT gen_random_uuid(), property_id uuid NOT NULL, reservation_id uuid, room_id uuid NOT NULL, customer_id uuid, status text NOT NULL DEFAULT 'in_house' CHECK (status IN ('in_house','checked_out')),
  checked_in_at timestamptz NOT NULL DEFAULT now(), checked_out_at timestamptz, expected_departure date NOT NULL, id_verified_at timestamptz, version int NOT NULL DEFAULT 1, updated_at timestamptz NOT NULL DEFAULT now(),
  PRIMARY KEY (tenant_id, id), UNIQUE (tenant_id, property_id, id), FOREIGN KEY (tenant_id, property_id, room_id) REFERENCES rooms (tenant_id, property_id, id), FOREIGN KEY (tenant_id, reservation_id) REFERENCES reservations (tenant_id, id),
  FOREIGN KEY (tenant_id, customer_id) REFERENCES customer_profiles (tenant_id, id), CHECK ((status='checked_out') = (checked_out_at IS NOT NULL))
);
CREATE UNIQUE INDEX one_inhouse_stay_per_room ON stays (tenant_id, room_id) WHERE status = 'in_house';
CREATE TABLE folios (
  tenant_id uuid NOT NULL, id uuid NOT NULL DEFAULT gen_random_uuid(), property_id uuid NOT NULL, stay_id uuid, reservation_id uuid, customer_id uuid, label text NOT NULL DEFAULT 'MASTER',
  status text NOT NULL DEFAULT 'open' CHECK (status IN ('open','closed')), currency char(3) NOT NULL DEFAULT 'INR', closed_at timestamptz, version int NOT NULL DEFAULT 1, updated_at timestamptz NOT NULL DEFAULT now(),
  PRIMARY KEY (tenant_id, id), UNIQUE (tenant_id, property_id, id), FOREIGN KEY (tenant_id, property_id, stay_id) REFERENCES stays (tenant_id, property_id, id), FOREIGN KEY (tenant_id, reservation_id) REFERENCES reservations (tenant_id, id)
);
-- Append-only. Charges positive, payments/credits negative; balance = sum. Corrections = reversing entry.
CREATE TABLE folio_entries (
  tenant_id uuid NOT NULL, id uuid NOT NULL DEFAULT gen_random_uuid(), property_id uuid NOT NULL, folio_id uuid NOT NULL, entry_type text NOT NULL CHECK (entry_type IN ('room_charge','tax','fb_charge','service','deposit','payment','refund','adjustment','no_show_fee','transfer')),
  amount_minor bigint NOT NULL CHECK (amount_minor <> 0), currency char(3) NOT NULL DEFAULT 'INR', description text NOT NULL, business_date date NOT NULL, source_domain text NOT NULL, source_id uuid,
  idempotency_key text NOT NULL, reverses_id uuid, posted_by uuid, posted_at timestamptz NOT NULL DEFAULT now(),
  PRIMARY KEY (tenant_id, id), UNIQUE (tenant_id, idempotency_key), FOREIGN KEY (tenant_id, property_id, folio_id) REFERENCES folios (tenant_id, property_id, id), FOREIGN KEY (tenant_id, reverses_id) REFERENCES folio_entries (tenant_id, id)
);
CREATE UNIQUE INDEX folio_source_once ON folio_entries (tenant_id, source_domain, source_id, entry_type) WHERE source_id IS NOT NULL AND reverses_id IS NULL;
CREATE OR REPLACE FUNCTION app.guard_folio_open() RETURNS trigger LANGUAGE plpgsql AS $$
DECLARE st text;
BEGIN SELECT status INTO st FROM folios WHERE tenant_id = NEW.tenant_id AND id = NEW.folio_id;
  IF st <> 'open' THEN RAISE EXCEPTION 'folio is closed' USING ERRCODE='42501'; END IF; RETURN NEW; END $$;
CREATE TRIGGER folio_entries_open BEFORE INSERT ON folio_entries FOR EACH ROW EXECUTE FUNCTION app.guard_folio_open();
CREATE TABLE guest_documents (  -- ID documents minimised: number encrypted by the app (envelope key in KMS), only last4 readable, retention mandatory
  tenant_id uuid NOT NULL, id uuid NOT NULL DEFAULT gen_random_uuid(), customer_id uuid NOT NULL, stay_id uuid, doc_type text NOT NULL CHECK (doc_type IN ('aadhaar_masked','passport','driving_licence','voter_id','visa','other')),
  number_ciphertext bytea NOT NULL, number_last4 char(4), file_id uuid, verified_by uuid, verified_at timestamptz, delete_after date NOT NULL, created_at timestamptz NOT NULL DEFAULT now(),
  PRIMARY KEY (tenant_id, id), FOREIGN KEY (tenant_id, customer_id) REFERENCES customer_profiles (tenant_id, id), FOREIGN KEY (tenant_id, file_id) REFERENCES file_objects (tenant_id, id)
);
CREATE TABLE hotel_service_requests (
  tenant_id uuid NOT NULL, id uuid NOT NULL DEFAULT gen_random_uuid(), property_id uuid NOT NULL, stay_id uuid NOT NULL, category text NOT NULL, details text, status text NOT NULL DEFAULT 'open' CHECK (status IN ('open','in_progress','done','cancelled')),
  created_at timestamptz NOT NULL DEFAULT now(), updated_at timestamptz NOT NULL DEFAULT now(), version int NOT NULL DEFAULT 1, PRIMARY KEY (tenant_id, id), FOREIGN KEY (tenant_id, property_id, stay_id) REFERENCES stays (tenant_id, property_id, id)
);
CREATE TABLE night_audits (
  tenant_id uuid NOT NULL, id uuid NOT NULL DEFAULT gen_random_uuid(), property_id uuid NOT NULL, business_date date NOT NULL, status text NOT NULL CHECK (status IN ('running','completed','failed')),
  run_by uuid, started_at timestamptz NOT NULL DEFAULT now(), completed_at timestamptz, summary jsonb NOT NULL DEFAULT '{}', PRIMARY KEY (tenant_id, id), UNIQUE (tenant_id, property_id, business_date), FOREIGN KEY (tenant_id, property_id) REFERENCES properties (tenant_id, id)
);
SELECT app.protect('customer_profiles'); SELECT app.protect('room_types','property_id'); SELECT app.protect('rooms','property_id'); SELECT app.protect('rate_plans','property_id'); SELECT app.protect('room_rates','property_id');
SELECT app.protect('room_type_inventory','property_id'); SELECT app.protect('group_blocks','property_id'); SELECT app.protect('group_block_rooms'); SELECT app.protect('reservations','property_id');
SELECT app.protect('reservation_status_history','property_id', true); SELECT app.protect('room_allocations','property_id'); SELECT app.protect('reservation_rooms','property_id'); SELECT app.protect('stays','property_id');
SELECT app.protect('folios','property_id'); SELECT app.protect('folio_entries','property_id', true); SELECT app.protect('guest_documents'); SELECT app.protect('hotel_service_requests','property_id'); SELECT app.protect('night_audits','property_id');
SELECT app.versioned('customer_profiles'); SELECT app.versioned('room_types'); SELECT app.versioned('rooms'); SELECT app.versioned('rate_plans'); SELECT app.versioned('group_blocks'); SELECT app.versioned('reservations');
SELECT app.versioned('stays'); SELECT app.versioned('folios'); SELECT app.versioned('hotel_service_requests');
