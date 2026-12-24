-- PHASE 07 HOUSEKEEPING & MAINTENANCE. Room condition lives on rooms (phase 04); tasks drive it via the service layer.
\set ON_ERROR_STOP on
CREATE TABLE housekeeping_tasks (
  tenant_id uuid NOT NULL, id uuid NOT NULL DEFAULT gen_random_uuid(), property_id uuid NOT NULL, room_id uuid NOT NULL, task_type text NOT NULL CHECK (task_type IN ('checkout_clean','stayover','turndown','deep_clean','inspection')),
  status text NOT NULL DEFAULT 'pending' CHECK (status IN ('pending','assigned','in_progress','done','inspected','rejected','cancelled')), assigned_to uuid, due_at timestamptz, started_at timestamptz, completed_at timestamptz,
  inspected_by uuid, notes text, created_at timestamptz NOT NULL DEFAULT now(), updated_at timestamptz NOT NULL DEFAULT now(), version int NOT NULL DEFAULT 1, PRIMARY KEY (tenant_id, id),
  FOREIGN KEY (tenant_id, property_id, room_id) REFERENCES rooms (tenant_id, property_id, id)
);
CREATE TABLE assets (
  tenant_id uuid NOT NULL, id uuid NOT NULL DEFAULT gen_random_uuid(), property_id uuid NOT NULL, code text NOT NULL, name text NOT NULL, location_label text, room_id uuid, status text NOT NULL DEFAULT 'in_service' CHECK (status IN ('in_service','under_repair','retired')),
  PRIMARY KEY (tenant_id, id), UNIQUE (tenant_id, property_id, id), UNIQUE (tenant_id, property_id, code), FOREIGN KEY (tenant_id, property_id) REFERENCES properties (tenant_id, id), FOREIGN KEY (tenant_id, property_id, room_id) REFERENCES rooms (tenant_id, property_id, id)
);
CREATE TABLE maintenance_requests (
  tenant_id uuid NOT NULL, id uuid NOT NULL DEFAULT gen_random_uuid(), property_id uuid NOT NULL, room_id uuid, asset_id uuid, title text NOT NULL, priority text NOT NULL DEFAULT 'normal' CHECK (priority IN ('low','normal','high','urgent')),
  status text NOT NULL DEFAULT 'open' CHECK (status IN ('open','assigned','in_progress','done','cancelled')), makes_room_ooo boolean NOT NULL DEFAULT false, assigned_to uuid, due_at timestamptz, completed_at timestamptz,
  created_at timestamptz NOT NULL DEFAULT now(), updated_at timestamptz NOT NULL DEFAULT now(), version int NOT NULL DEFAULT 1, PRIMARY KEY (tenant_id, id),
  FOREIGN KEY (tenant_id, property_id, room_id) REFERENCES rooms (tenant_id, property_id, id), FOREIGN KEY (tenant_id, property_id, asset_id) REFERENCES assets (tenant_id, property_id, id)
);
CREATE TABLE preventive_maintenance_plans (
  tenant_id uuid NOT NULL, id uuid NOT NULL DEFAULT gen_random_uuid(), property_id uuid NOT NULL, asset_id uuid NOT NULL, interval_days int NOT NULL CHECK (interval_days > 0), next_due date NOT NULL, checklist jsonb NOT NULL DEFAULT '[]',
  PRIMARY KEY (tenant_id, id), FOREIGN KEY (tenant_id, property_id, asset_id) REFERENCES assets (tenant_id, property_id, id)
);
CREATE TABLE inspection_records (
  tenant_id uuid NOT NULL, id uuid NOT NULL DEFAULT gen_random_uuid(), property_id uuid NOT NULL, room_id uuid, asset_id uuid, inspector_id uuid NOT NULL, result text NOT NULL CHECK (result IN ('pass','fail')), checklist jsonb NOT NULL DEFAULT '[]',
  at timestamptz NOT NULL DEFAULT now(), PRIMARY KEY (tenant_id, id), FOREIGN KEY (tenant_id, property_id) REFERENCES properties (tenant_id, id)
);
CREATE TABLE lost_found_items (
  tenant_id uuid NOT NULL, id uuid NOT NULL DEFAULT gen_random_uuid(), property_id uuid NOT NULL, room_id uuid, description text NOT NULL, found_at timestamptz NOT NULL DEFAULT now(), status text NOT NULL DEFAULT 'stored' CHECK (status IN ('stored','returned','disposed')),
  PRIMARY KEY (tenant_id, id), FOREIGN KEY (tenant_id, property_id) REFERENCES properties (tenant_id, id)
);
SELECT app.protect('housekeeping_tasks','property_id'); SELECT app.protect('assets','property_id'); SELECT app.protect('maintenance_requests','property_id'); SELECT app.protect('preventive_maintenance_plans','property_id');
SELECT app.protect('inspection_records','property_id'); SELECT app.protect('lost_found_items','property_id'); SELECT app.versioned('housekeeping_tasks'); SELECT app.versioned('maintenance_requests');
