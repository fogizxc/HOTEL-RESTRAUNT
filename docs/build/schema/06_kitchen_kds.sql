-- PHASE 06 KITCHEN DISPLAY: stations, routing, tickets, ticket events, SLA.
\set ON_ERROR_STOP on
CREATE TABLE kitchen_stations (
  tenant_id uuid NOT NULL, id uuid NOT NULL DEFAULT gen_random_uuid(), property_id uuid NOT NULL, outlet_id uuid NOT NULL, code text NOT NULL, name text NOT NULL, status text NOT NULL DEFAULT 'active',
  prep_sla_minutes int NOT NULL DEFAULT 15 CHECK (prep_sla_minutes > 0), PRIMARY KEY (tenant_id, id), UNIQUE (tenant_id, outlet_id, code), UNIQUE (tenant_id, outlet_id, id),
  FOREIGN KEY (tenant_id, property_id, outlet_id) REFERENCES outlets (tenant_id, property_id, id)
);
CREATE TABLE kot_routing_rules (
  tenant_id uuid NOT NULL, id uuid NOT NULL DEFAULT gen_random_uuid(), outlet_id uuid NOT NULL, category_id uuid, item_id uuid, station_id uuid NOT NULL, course int NOT NULL DEFAULT 1 CHECK (course >= 1),
  PRIMARY KEY (tenant_id, id), CHECK (category_id IS NOT NULL OR item_id IS NOT NULL), FOREIGN KEY (tenant_id, outlet_id, station_id) REFERENCES kitchen_stations (tenant_id, outlet_id, id),
  FOREIGN KEY (tenant_id, category_id) REFERENCES menu_categories (tenant_id, id), FOREIGN KEY (tenant_id, item_id) REFERENCES menu_items (tenant_id, id)
);
CREATE TABLE kitchen_tickets (
  tenant_id uuid NOT NULL, id uuid NOT NULL DEFAULT gen_random_uuid(), property_id uuid NOT NULL, outlet_id uuid NOT NULL, order_id uuid NOT NULL, station_id uuid NOT NULL, ticket_no int NOT NULL, revision int NOT NULL DEFAULT 1,
  status text NOT NULL DEFAULT 'new' CHECK (status IN ('new','acknowledged','preparing','ready','served','cancelled')), fired_at timestamptz NOT NULL DEFAULT now(), ready_at timestamptz, updated_at timestamptz NOT NULL DEFAULT now(), version int NOT NULL DEFAULT 1,
  PRIMARY KEY (tenant_id, id), UNIQUE (tenant_id, outlet_id, id), UNIQUE (tenant_id, order_id, station_id, revision), FOREIGN KEY (tenant_id, outlet_id, order_id) REFERENCES orders (tenant_id, outlet_id, id),
  FOREIGN KEY (tenant_id, outlet_id, station_id) REFERENCES kitchen_stations (tenant_id, outlet_id, id), FOREIGN KEY (tenant_id, property_id, outlet_id) REFERENCES outlets (tenant_id, property_id, id)
);
CREATE TABLE kitchen_ticket_items (
  tenant_id uuid NOT NULL, id uuid NOT NULL DEFAULT gen_random_uuid(), outlet_id uuid NOT NULL, ticket_id uuid NOT NULL, order_item_id uuid NOT NULL, quantity int NOT NULL CHECK (quantity > 0),
  status text NOT NULL DEFAULT 'new' CHECK (status IN ('new','preparing','ready','cancelled')), refire_of_id uuid, PRIMARY KEY (tenant_id, id), UNIQUE (tenant_id, ticket_id, order_item_id, refire_of_id),
  FOREIGN KEY (tenant_id, outlet_id, ticket_id) REFERENCES kitchen_tickets (tenant_id, outlet_id, id), FOREIGN KEY (tenant_id, order_item_id) REFERENCES order_items (tenant_id, id), FOREIGN KEY (tenant_id, refire_of_id) REFERENCES kitchen_ticket_items (tenant_id, id)
);
CREATE TABLE kitchen_ticket_events (
  tenant_id uuid NOT NULL, id uuid NOT NULL DEFAULT gen_random_uuid(), outlet_id uuid NOT NULL, ticket_id uuid NOT NULL, event_type text NOT NULL, actor_user_id uuid, at timestamptz NOT NULL DEFAULT now(), detail jsonb NOT NULL DEFAULT '{}',
  PRIMARY KEY (tenant_id, id), FOREIGN KEY (tenant_id, outlet_id, ticket_id) REFERENCES kitchen_tickets (tenant_id, outlet_id, id)
);
SELECT app.protect('kitchen_stations','property_id'); SELECT app.protect('kot_routing_rules'); SELECT app.protect('kitchen_tickets','property_id'); SELECT app.protect('kitchen_ticket_items');
SELECT app.protect('kitchen_ticket_events', NULL, true); SELECT app.versioned('kitchen_tickets');
