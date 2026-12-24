-- Tenant isolation + invariant tests. Runs as superuser, switches to the real runtime roles with SET ROLE.
-- Any failed assertion raises and stops the run (non-zero exit).
\set ON_ERROR_STOP on
\set A '11111111-1111-1111-1111-111111111111'
\set B '22222222-2222-2222-2222-222222222222'
CREATE SCHEMA IF NOT EXISTS t; GRANT USAGE ON SCHEMA t TO hos_app, hos_platform, hos_owner;
CREATE OR REPLACE FUNCTION t.err(q text) RETURNS text LANGUAGE plpgsql AS $$ BEGIN EXECUTE q; RETURN 'OK'; EXCEPTION WHEN OTHERS THEN RETURN SQLSTATE; END $$;
CREATE OR REPLACE FUNCTION t.cnt(q text) RETURNS bigint LANGUAGE plpgsql AS $$ DECLARE n bigint; BEGIN EXECUTE q; GET DIAGNOSTICS n = ROW_COUNT; RETURN n; END $$;
CREATE OR REPLACE FUNCTION t.check(n text, ok boolean) RETURNS void LANGUAGE plpgsql AS $$ BEGIN IF ok IS TRUE THEN RAISE NOTICE 'PASS: %', n; ELSE RAISE EXCEPTION 'FAIL: %', n; END IF; END $$;
GRANT EXECUTE ON FUNCTION t.err(text), t.cnt(text), t.check(text, boolean) TO hos_app, hos_platform, hos_owner;
CREATE OR REPLACE FUNCTION t.ctx(tid text, props text DEFAULT '') RETURNS void LANGUAGE sql AS $$ SELECT set_config('app.tenant_id', tid, false), set_config('app.property_ids', props, false) $$;
GRANT EXECUTE ON FUNCTION t.ctx(text, text) TO hos_app;

-- ---------- seed (as the real roles) ----------
SET ROLE hos_platform;
INSERT INTO tenants (id, legal_name, display_name) VALUES (:'A','Tenant A Pvt Ltd','A'), (:'B','Tenant B Pvt Ltd','B');
RESET ROLE; SET ROLE hos_app;
INSERT INTO users (id, email, password_hash, display_name) VALUES ('aaaaaaaa-0000-0000-0000-000000000001','a@example.test','x','A user'), ('bbbbbbbb-0000-0000-0000-000000000001','b@example.test','x','B user');
SELECT t.ctx(:'A');
INSERT INTO legal_entities (tenant_id, id, legal_name, gstin) VALUES (:'A','a1111111-0000-0000-0000-000000000001','A LE','09ABCDE1234F1Z5');
INSERT INTO properties (tenant_id, id, legal_entity_id, code, name, property_type) VALUES
 (:'A','a2222222-0000-0000-0000-000000000001','a1111111-0000-0000-0000-000000000001','P1','A Hotel','mixed'),
 (:'A','a2222222-0000-0000-0000-000000000002','a1111111-0000-0000-0000-000000000001','P2','A Second','hotel');
INSERT INTO outlets (tenant_id, id, property_id, code, name) VALUES (:'A','a3333333-0000-0000-0000-000000000001','a2222222-0000-0000-0000-000000000001','O1','Dine');
INSERT INTO room_types (tenant_id, id, property_id, code, name, max_adults) VALUES (:'A','a4444444-0000-0000-0000-000000000001','a2222222-0000-0000-0000-000000000001','DLX','Deluxe',2),
 (:'A','a4444444-0000-0000-0000-000000000002','a2222222-0000-0000-0000-000000000002','STD','Standard',2);
INSERT INTO rooms (tenant_id, id, property_id, room_type_id, room_number) VALUES (:'A','a5555555-0000-0000-0000-000000000001','a2222222-0000-0000-0000-000000000001','a4444444-0000-0000-0000-000000000001','101'),
 (:'A','a5555555-0000-0000-0000-000000000002','a2222222-0000-0000-0000-000000000002','a4444444-0000-0000-0000-000000000002','201');
SELECT t.ctx(:'B');
INSERT INTO legal_entities (tenant_id, id, legal_name) VALUES (:'B','b1111111-0000-0000-0000-000000000001','B LE');
INSERT INTO properties (tenant_id, id, legal_entity_id, code, name, property_type) VALUES (:'B','b2222222-0000-0000-0000-000000000001','b1111111-0000-0000-0000-000000000001','P1','B Hotel','hotel');
RESET ROLE;

-- ---------- 1. isolation ----------
SET ROLE hos_app;
SELECT t.ctx('');
SELECT t.check('no tenant context => zero rows readable', (SELECT count(*) FROM properties) = 0);
SELECT t.check('no tenant context => insert denied (RLS)', t.err($q$INSERT INTO properties (tenant_id,legal_entity_id,code,name,property_type) VALUES ('11111111-1111-1111-1111-111111111111','a1111111-0000-0000-0000-000000000001','X','X','hotel')$q$) = '42501');
SELECT t.ctx(:'A');
SELECT t.check('tenant A sees only its 2 properties', (SELECT count(*) FROM properties) = 2 AND (SELECT count(DISTINCT tenant_id) FROM properties) = 1);
SELECT t.check('tenant A sees only its own tenants row', (SELECT count(*) FROM tenants) = 1);
SELECT t.check('A cannot read B property by id', (SELECT count(*) FROM properties WHERE id='b2222222-0000-0000-0000-000000000001') = 0);
SELECT t.check('A cannot insert rows for tenant B (WITH CHECK)', t.err($q$INSERT INTO properties (tenant_id,legal_entity_id,code,name,property_type) VALUES ('22222222-2222-2222-2222-222222222222','b1111111-0000-0000-0000-000000000001','Y','Y','hotel')$q$) = '42501');
SELECT t.check('A cannot update B rows (0 rows affected)', t.cnt($q$UPDATE properties SET name='hacked' WHERE id='b2222222-0000-0000-0000-000000000001'$q$) = 0);
SELECT t.check('composite FK blocks A row pointing at B property', t.err($q$INSERT INTO outlets (tenant_id,property_id,code,name) VALUES ('11111111-1111-1111-1111-111111111111','b2222222-0000-0000-0000-000000000001','Z','Z')$q$) = '23503');
SELECT t.check('composite FK blocks room type from another property', t.err($q$INSERT INTO rooms (tenant_id,property_id,room_type_id,room_number) VALUES ('11111111-1111-1111-1111-111111111111','a2222222-0000-0000-0000-000000000001','a4444444-0000-0000-0000-000000000002','999')$q$) = '23503');
SELECT t.ctx(:'A', 'a2222222-0000-0000-0000-000000000001');
SELECT t.check('property scope hides other property rooms', (SELECT count(*) FROM rooms) = 1 AND (SELECT count(*) FROM rooms WHERE room_number='201') = 0);
SELECT t.check('property scope blocks write into other property', t.err($q$INSERT INTO rooms (tenant_id,property_id,room_type_id,room_number) VALUES ('11111111-1111-1111-1111-111111111111','a2222222-0000-0000-0000-000000000002','a4444444-0000-0000-0000-000000000002','202')$q$) = '42501');
SELECT t.ctx(:'A');
RESET ROLE;
SET ROLE hos_platform;
SELECT t.check('platform role cannot read tenant business tables', t.err('SELECT count(*) FROM properties') = '42501');
RESET ROLE; SET ROLE hos_app;
SELECT t.check('runtime role cannot create tables', t.err('CREATE TABLE public.evil(x int)') = '42501');
SELECT t.check('runtime role cannot disable RLS', t.err('ALTER TABLE properties DISABLE ROW LEVEL SECURITY') = '42501');

-- ---------- 2. append-only ----------
SELECT t.ctx(:'A');
INSERT INTO audit_events (tenant_id, actor_type, action, entity_type) VALUES (:'A','system','test.created','x');
SELECT t.check('audit UPDATE denied to runtime', t.err($q$UPDATE audit_events SET action='tampered'$q$) = '42501');
SELECT t.check('audit DELETE denied to runtime', t.err('DELETE FROM audit_events') = '42501');
RESET ROLE;  -- superuser bypasses RLS, so only the trigger stands in the way
SELECT t.check('audit UPDATE blocked by trigger even for a superuser', t.err($q$UPDATE audit_events SET action='tampered'$q$) = '42501');
SELECT t.check('audit TRUNCATE blocked by trigger', t.err('TRUNCATE audit_events') = '42501');
RESET ROLE; SET ROLE hos_app;

-- ---------- 3. double booking, overbooking, tables ----------
SELECT t.ctx(:'A');
INSERT INTO room_allocations (tenant_id, property_id, room_id, during, kind) VALUES (:'A','a2222222-0000-0000-0000-000000000001','a5555555-0000-0000-0000-000000000001','[2027-01-10,2027-01-12)','reservation');
SELECT t.check('overlapping room allocation rejected (double booking)', t.err($q$INSERT INTO room_allocations (tenant_id,property_id,room_id,during,kind) VALUES ('11111111-1111-1111-1111-111111111111','a2222222-0000-0000-0000-000000000001','a5555555-0000-0000-0000-000000000001','[2027-01-11,2027-01-13)','reservation')$q$) = '23P01');
SELECT t.check('back-to-back stay (checkout day = next arrival) allowed', t.err($q$INSERT INTO room_allocations (tenant_id,property_id,room_id,during,kind) VALUES ('11111111-1111-1111-1111-111111111111','a2222222-0000-0000-0000-000000000001','a5555555-0000-0000-0000-000000000001','[2027-01-12,2027-01-14)','reservation')$q$) = 'OK');
SELECT t.check('out-of-order block also collides with a booking', t.err($q$INSERT INTO room_allocations (tenant_id,property_id,room_id,during,kind,reason) VALUES ('11111111-1111-1111-1111-111111111111','a2222222-0000-0000-0000-000000000001','a5555555-0000-0000-0000-000000000001','[2027-01-13,2027-01-15)','block','AC repair')$q$) = '23P01');
INSERT INTO room_type_inventory (tenant_id, property_id, room_type_id, inv_date, total) VALUES (:'A','a2222222-0000-0000-0000-000000000001','a4444444-0000-0000-0000-000000000001','2027-01-10',2);
SELECT t.check('selling 2 of 2 rooms OK', t.err($q$UPDATE room_type_inventory SET sold=2$q$) = 'OK');
SELECT t.check('selling a 3rd of 2 rooms rejected (overbooking off by default)', t.err($q$UPDATE room_type_inventory SET sold=3$q$) = '23514');
SELECT t.check('explicit overbook_limit=1 permits a 3rd', t.err($q$UPDATE room_type_inventory SET overbook_limit=1, sold=3$q$) = 'OK');
INSERT INTO dining_tables (tenant_id, id, property_id, outlet_id, code, seats) VALUES (:'A','a6666666-0000-0000-0000-000000000001','a2222222-0000-0000-0000-000000000001','a3333333-0000-0000-0000-000000000001','T1',4);
INSERT INTO table_sessions (tenant_id, property_id, outlet_id, table_id) VALUES (:'A','a2222222-0000-0000-0000-000000000001','a3333333-0000-0000-0000-000000000001','a6666666-0000-0000-0000-000000000001');
SELECT t.check('second active session on one table rejected', t.err($q$INSERT INTO table_sessions (tenant_id,property_id,outlet_id,table_id) VALUES ('11111111-1111-1111-1111-111111111111','a2222222-0000-0000-0000-000000000001','a3333333-0000-0000-0000-000000000001','a6666666-0000-0000-0000-000000000001')$q$) = '23505');
INSERT INTO table_reservations (tenant_id, property_id, outlet_id, table_id, party_size, during) VALUES (:'A','a2222222-0000-0000-0000-000000000001','a3333333-0000-0000-0000-000000000001','a6666666-0000-0000-0000-000000000001',2,'[2027-01-10 19:00+05:30,2027-01-10 21:00+05:30)');
SELECT t.check('overlapping table reservation rejected', t.err($q$INSERT INTO table_reservations (tenant_id,property_id,outlet_id,table_id,party_size,during) VALUES ('11111111-1111-1111-1111-111111111111','a2222222-0000-0000-0000-000000000001','a3333333-0000-0000-0000-000000000001','a6666666-0000-0000-0000-000000000001',2,'[2027-01-10 20:00+05:30,2027-01-10 22:00+05:30)')$q$) = '23P01');
UPDATE rooms SET floor='1' WHERE id='a5555555-0000-0000-0000-000000000001';
SELECT t.check('optimistic version auto-increments on update', (SELECT version FROM rooms WHERE id='a5555555-0000-0000-0000-000000000001') = 2);

-- ---------- 4. idempotency, folio, stays ----------
INSERT INTO idempotency_records (tenant_id, operation, key, request_hash) VALUES (:'A','order.create','key-12345678','\x01');
SELECT t.check('duplicate idempotency key rejected', t.err($q$INSERT INTO idempotency_records (tenant_id,operation,key,request_hash) VALUES ('11111111-1111-1111-1111-111111111111','order.create','key-12345678','\x02')$q$) = '23505');
INSERT INTO customer_profiles (tenant_id, id, full_name) VALUES (:'A','a7777777-0000-0000-0000-000000000001','Synthetic Guest');
INSERT INTO stays (tenant_id, id, property_id, room_id, customer_id, expected_departure) VALUES (:'A','a8888888-0000-0000-0000-000000000001','a2222222-0000-0000-0000-000000000001','a5555555-0000-0000-0000-000000000001','a7777777-0000-0000-0000-000000000001','2027-01-12');
SELECT t.check('second in-house stay in same room rejected', t.err($q$INSERT INTO stays (tenant_id,property_id,room_id,expected_departure) VALUES ('11111111-1111-1111-1111-111111111111','a2222222-0000-0000-0000-000000000001','a5555555-0000-0000-0000-000000000001','2027-01-12')$q$) = '23505');
INSERT INTO folios (tenant_id, id, property_id, stay_id) VALUES (:'A','a9999999-0000-0000-0000-000000000001','a2222222-0000-0000-0000-000000000001','a8888888-0000-0000-0000-000000000001');
INSERT INTO folio_entries (tenant_id, property_id, folio_id, entry_type, amount_minor, description, business_date, source_domain, source_id, idempotency_key)
 VALUES (:'A','a2222222-0000-0000-0000-000000000001','a9999999-0000-0000-0000-000000000001','fb_charge',50000,'Dinner','2027-01-10','restaurant_order','c0000000-0000-0000-0000-000000000001','folio-key-0001');
SELECT t.check('same restaurant order cannot be posted to folio twice', t.err($q$INSERT INTO folio_entries (tenant_id,property_id,folio_id,entry_type,amount_minor,description,business_date,source_domain,source_id,idempotency_key) VALUES ('11111111-1111-1111-1111-111111111111','a2222222-0000-0000-0000-000000000001','a9999999-0000-0000-0000-000000000001','fb_charge',50000,'Dinner','2027-01-10','restaurant_order','c0000000-0000-0000-0000-000000000001','folio-key-0002')$q$) = '23505');
SELECT t.check('folio entry cannot be edited', t.err('UPDATE folio_entries SET amount_minor = 1') = '42501');
SELECT t.check('folio entry cannot be deleted', t.err('DELETE FROM folio_entries') = '42501');
UPDATE folios SET status='closed', closed_at=now() WHERE id='a9999999-0000-0000-0000-000000000001';
SELECT t.check('closed folio rejects new entries', t.err($q$INSERT INTO folio_entries (tenant_id,property_id,folio_id,entry_type,amount_minor,description,business_date,source_domain,idempotency_key) VALUES ('11111111-1111-1111-1111-111111111111','a2222222-0000-0000-0000-000000000001','a9999999-0000-0000-0000-000000000001','service',100,'late','2027-01-12','pms','folio-key-0003')$q$) = '42501');

-- ---------- 5. invoices (gapless, immutable) ----------
INSERT INTO invoice_series (tenant_id, legal_entity_id, fiscal_year, series, prefix) VALUES (:'A','a1111111-0000-0000-0000-000000000001','26-27','TAX','INV');
SELECT t.check('first invoice number is INV/26-27/000001', app.next_invoice_number('a1111111-0000-0000-0000-000000000001','26-27','TAX') = 'INV/26-27/000001');
DO $$ BEGIN
  BEGIN PERFORM app.next_invoice_number('a1111111-0000-0000-0000-000000000001','26-27','TAX'); RAISE EXCEPTION 'rollback'; EXCEPTION WHEN OTHERS THEN NULL; END;
  PERFORM t.check('rolled-back invoice does not burn a number (gapless)', app.next_invoice_number('a1111111-0000-0000-0000-000000000001','26-27','TAX') = 'INV/26-27/000002');
END $$;
INSERT INTO invoices (tenant_id, id, legal_entity_id, property_id, kind, source_type, source_id, subtotal_minor, tax_minor, total_minor) VALUES (:'A','d0000000-0000-0000-0000-000000000001','a1111111-0000-0000-0000-000000000001','a2222222-0000-0000-0000-000000000001','tax_invoice','manual','c0000000-0000-0000-0000-000000000002',100000,5000,105000);
SELECT t.check('invoice total must equal components (CHECK)', t.err($q$INSERT INTO invoices (tenant_id,legal_entity_id,property_id,kind,source_type,source_id,subtotal_minor,tax_minor,total_minor) VALUES ('11111111-1111-1111-1111-111111111111','a1111111-0000-0000-0000-000000000001','a2222222-0000-0000-0000-000000000001','tax_invoice','manual','c0000000-0000-0000-0000-000000000003',100,5,999)$q$) = '23514');
INSERT INTO invoice_lines (tenant_id, property_id, invoice_id, line_no, description, quantity, unit_price_minor, taxable_minor, rate_bps) VALUES (:'A','a2222222-0000-0000-0000-000000000001','d0000000-0000-0000-0000-000000000001',1,'Room',1,100000,100000,500);
UPDATE invoices SET status='finalized', number='INV/26-27/000003', issued_at=now() WHERE id='d0000000-0000-0000-0000-000000000001';
SELECT t.check('finalized invoice cannot be updated', t.err($q$UPDATE invoices SET buyer_name='x' WHERE id='d0000000-0000-0000-0000-000000000001'$q$) = '42501');
SELECT t.check('finalized invoice cannot be deleted', t.err($q$DELETE FROM invoices WHERE id='d0000000-0000-0000-0000-000000000001'$q$) = '42501');
SELECT t.check('finalized invoice lines cannot change', t.err($q$UPDATE invoice_lines SET unit_price_minor = 1$q$) = '42501');
SELECT t.check('finalized invoice rejects new lines', t.err($q$INSERT INTO invoice_lines (tenant_id,property_id,invoice_id,line_no,description,quantity,unit_price_minor,taxable_minor) VALUES ('11111111-1111-1111-1111-111111111111','a2222222-0000-0000-0000-000000000001','d0000000-0000-0000-0000-000000000001',2,'x',1,1,1)$q$) = '42501');
SELECT t.check('credit note requires an original invoice', t.err($q$INSERT INTO invoices (tenant_id,legal_entity_id,property_id,kind,source_type,source_id,subtotal_minor,tax_minor,total_minor) VALUES ('11111111-1111-1111-1111-111111111111','a1111111-0000-0000-0000-000000000001','a2222222-0000-0000-0000-000000000001','credit_note','manual','c0000000-0000-0000-0000-000000000004',100,5,105)$q$) = '23514');

-- ---------- 6. payments, refunds, webhooks, cash ----------
INSERT INTO payments (tenant_id, id, property_id, tender, amount_minor, status, provider_payment_id, captured_at) VALUES (:'A','e0000000-0000-0000-0000-000000000001','a2222222-0000-0000-0000-000000000001','online',100000,'captured','pay_TEST0001',now());
SELECT t.check('duplicate provider payment id rejected', t.err($q$INSERT INTO payments (tenant_id,property_id,tender,amount_minor,status,provider_payment_id,captured_at) VALUES ('11111111-1111-1111-1111-111111111111','a2222222-0000-0000-0000-000000000001','online',100000,'captured','pay_TEST0001',now())$q$) = '23505');
INSERT INTO refunds (tenant_id, payment_id, amount_minor, reason, requested_by, idempotency_key) VALUES (:'A','e0000000-0000-0000-0000-000000000001',60000,'test','aaaaaaaa-0000-0000-0000-000000000001','refund-key-1');
SELECT t.check('refund beyond refundable balance rejected', t.err($q$INSERT INTO refunds (tenant_id,payment_id,amount_minor,reason,requested_by,idempotency_key) VALUES ('11111111-1111-1111-1111-111111111111','e0000000-0000-0000-0000-000000000001',50000,'test','aaaaaaaa-0000-0000-0000-000000000001','refund-key-2')$q$) = '23514');
SELECT t.check('remaining refundable amount still works', t.err($q$INSERT INTO refunds (tenant_id,payment_id,amount_minor,reason,requested_by,idempotency_key) VALUES ('11111111-1111-1111-1111-111111111111','e0000000-0000-0000-0000-000000000001',40000,'test','aaaaaaaa-0000-0000-0000-000000000001','refund-key-3')$q$) = 'OK');
SELECT t.check('refund approver must differ from requester', t.err($q$INSERT INTO refunds (tenant_id,payment_id,amount_minor,reason,requested_by,approved_by,idempotency_key) VALUES ('11111111-1111-1111-1111-111111111111','e0000000-0000-0000-0000-000000000001',1,'x','aaaaaaaa-0000-0000-0000-000000000001','aaaaaaaa-0000-0000-0000-000000000001','refund-key-4')$q$) = '23514');
INSERT INTO payment_allocations (tenant_id, property_id, payment_id, target_type, target_id, amount_minor) VALUES (:'A','a2222222-0000-0000-0000-000000000001','e0000000-0000-0000-0000-000000000001','invoice','d0000000-0000-0000-0000-000000000001',100000);
SELECT t.check('same payment cannot be allocated twice to one invoice', t.err($q$INSERT INTO payment_allocations (tenant_id,property_id,payment_id,target_type,target_id,amount_minor) VALUES ('11111111-1111-1111-1111-111111111111','a2222222-0000-0000-0000-000000000001','e0000000-0000-0000-0000-000000000001','invoice','d0000000-0000-0000-0000-000000000001',1)$q$) = '23505');
INSERT INTO webhook_receipts (provider, event_id, signature_valid, body_sha256) VALUES ('razorpay','evt_TEST0001',true,'\xabcd');
SELECT t.check('duplicate webhook event id rejected (replay safe)', t.err($q$INSERT INTO webhook_receipts (provider,event_id,signature_valid,body_sha256) VALUES ('razorpay','evt_TEST0001',true,'\xabcd')$q$) = '23505');
INSERT INTO cash_drawers (tenant_id, id, property_id, code) VALUES (:'A','f0000000-0000-0000-0000-000000000001','a2222222-0000-0000-0000-000000000001','FRONT');
INSERT INTO cash_shifts (tenant_id, id, drawer_id, property_id, cashier_user_id, opening_float_minor) VALUES (:'A','f1000000-0000-0000-0000-000000000001','f0000000-0000-0000-0000-000000000001','a2222222-0000-0000-0000-000000000001','aaaaaaaa-0000-0000-0000-000000000001',200000);
SELECT t.check('second open shift on same drawer rejected', t.err($q$INSERT INTO cash_shifts (tenant_id,drawer_id,property_id,cashier_user_id,opening_float_minor) VALUES ('11111111-1111-1111-1111-111111111111','f0000000-0000-0000-0000-000000000001','a2222222-0000-0000-0000-000000000001','aaaaaaaa-0000-0000-0000-000000000001',0)$q$) = '23505');
SELECT t.check('shift cannot close without a count', t.err($q$UPDATE cash_shifts SET status='closed', closed_at=now() WHERE id='f1000000-0000-0000-0000-000000000001'$q$) = '23514');
SELECT t.check('non-zero cash variance requires a reason', t.err($q$UPDATE cash_shifts SET status='closed', closed_at=now(), expected_minor=250000, counted_minor=249000, variance_minor=-1000 WHERE id='f1000000-0000-0000-0000-000000000001'$q$) = '23514');
UPDATE cash_shifts SET status='closed', closed_at=now(), expected_minor=250000, counted_minor=249000, variance_minor=-1000, variance_reason='short change given' WHERE id='f1000000-0000-0000-0000-000000000001';
SELECT t.check('closed cash shift is immutable', t.err($q$UPDATE cash_shifts SET counted_minor=250000 WHERE id='f1000000-0000-0000-0000-000000000001'$q$) = '42501');

-- ---------- 7. orders, split bills ----------
INSERT INTO menu_items (tenant_id, id, outlet_id, name, base_price_minor, tax_code) VALUES (:'A','b1000000-0000-0000-0000-000000000001','a3333333-0000-0000-0000-000000000001','Paneer Tikka',30000,'GST5');
INSERT INTO orders (tenant_id, id, property_id, outlet_id, channel, subtotal_minor, total_minor, idempotency_key) VALUES (:'A','b2000000-0000-0000-0000-000000000001','a2222222-0000-0000-0000-000000000001','a3333333-0000-0000-0000-000000000001','pos',30000,30000,'order-key-0001');
SELECT t.check('duplicate order idempotency key rejected', t.err($q$INSERT INTO orders (tenant_id,property_id,outlet_id,channel,subtotal_minor,total_minor,idempotency_key) VALUES ('11111111-1111-1111-1111-111111111111','a2222222-0000-0000-0000-000000000001','a3333333-0000-0000-0000-000000000001','pos',1,1,'order-key-0001')$q$) = '23505');
SELECT t.check('room_qr order must be tied to a stay', t.err($q$INSERT INTO orders (tenant_id,property_id,outlet_id,channel,subtotal_minor,total_minor,idempotency_key) VALUES ('11111111-1111-1111-1111-111111111111','a2222222-0000-0000-0000-000000000001','a3333333-0000-0000-0000-000000000001','room_qr',1,1,'order-key-0002')$q$) = '23514');
INSERT INTO order_items (tenant_id, id, order_id, outlet_id, item_id, item_name, quantity, unit_price_minor, tax_code, tax_rate_bps, line_total_minor) VALUES (:'A','b3000000-0000-0000-0000-000000000001','b2000000-0000-0000-0000-000000000001','a3333333-0000-0000-0000-000000000001','b1000000-0000-0000-0000-000000000001','Paneer Tikka',1,30000,'GST5',500,30000);
INSERT INTO bills (tenant_id, id, property_id, outlet_id, order_id, subtotal_minor, total_minor) VALUES (:'A','b4000000-0000-0000-0000-000000000001','a2222222-0000-0000-0000-000000000001','a3333333-0000-0000-0000-000000000001','b2000000-0000-0000-0000-000000000001',20000,20000),
  (:'A','b4000000-0000-0000-0000-000000000002','a2222222-0000-0000-0000-000000000001','a3333333-0000-0000-0000-000000000001','b2000000-0000-0000-0000-000000000001',10000,10000);
INSERT INTO bill_items (tenant_id, property_id, bill_id, order_item_id, amount_minor) VALUES (:'A','a2222222-0000-0000-0000-000000000001','b4000000-0000-0000-0000-000000000001','b3000000-0000-0000-0000-000000000001',20000),
  (:'A','a2222222-0000-0000-0000-000000000001','b4000000-0000-0000-0000-000000000002','b3000000-0000-0000-0000-000000000001',10000);
SELECT t.check('split bills summing to the line total accepted', (SELECT sum(amount_minor) FROM bill_items) = 30000);
INSERT INTO bills (tenant_id, id, property_id, outlet_id, order_id, subtotal_minor, total_minor) VALUES (:'A','b4000000-0000-0000-0000-000000000003','a2222222-0000-0000-0000-000000000001','a3333333-0000-0000-0000-000000000001','b2000000-0000-0000-0000-000000000001',1,1);
SELECT t.check('over-allocating an order line across bills rejected', t.err($q$INSERT INTO bill_items (tenant_id,property_id,bill_id,order_item_id,amount_minor) VALUES ('11111111-1111-1111-1111-111111111111','a2222222-0000-0000-0000-000000000001','b4000000-0000-0000-0000-000000000003','b3000000-0000-0000-0000-000000000001',1)$q$) = '23514');

-- ---------- 8. inventory ----------
INSERT INTO units_of_measure (tenant_id, id, code, name) VALUES (:'A','c1000000-0000-0000-0000-000000000001','KG','Kilogram');
INSERT INTO inventory_items (tenant_id, id, sku, name, base_uom_id) VALUES (:'A','c2000000-0000-0000-0000-000000000001','FLOUR','Flour','c1000000-0000-0000-0000-000000000001');
INSERT INTO stock_locations (tenant_id, id, property_id, code, name) VALUES (:'A','c3000000-0000-0000-0000-000000000001','a2222222-0000-0000-0000-000000000001','MAIN','Main store');
INSERT INTO inventory_ledger_entries (tenant_id, property_id, item_id, location_id, kind, delta, source_type, idempotency_key) VALUES (:'A','a2222222-0000-0000-0000-000000000001','c2000000-0000-0000-0000-000000000001','c3000000-0000-0000-0000-000000000001','receipt',5,'goods_receipt','stock-key-0001');
SELECT t.check('receipt of 5 kg updates balance via ledger trigger', (SELECT qty_on_hand FROM stock_balances) = 5);
SELECT t.check('issuing 10 kg when 5 on hand rejected (no negative stock)', t.err($q$INSERT INTO inventory_ledger_entries (tenant_id,property_id,item_id,location_id,kind,delta,source_type,idempotency_key) VALUES ('11111111-1111-1111-1111-111111111111','a2222222-0000-0000-0000-000000000001','c2000000-0000-0000-0000-000000000001','c3000000-0000-0000-0000-000000000001','issue',-10,'order','stock-key-0002')$q$) = '23514');
SELECT t.check('failed issue left balance unchanged', (SELECT qty_on_hand FROM stock_balances) = 5);
SELECT t.check('duplicate stock movement idempotency key rejected', t.err($q$INSERT INTO inventory_ledger_entries (tenant_id,property_id,item_id,location_id,kind,delta,source_type,idempotency_key) VALUES ('11111111-1111-1111-1111-111111111111','a2222222-0000-0000-0000-000000000001','c2000000-0000-0000-0000-000000000001','c3000000-0000-0000-0000-000000000001','receipt',5,'goods_receipt','stock-key-0001')$q$) = '23505');
SELECT t.check('app cannot write stock_balances directly', t.err('UPDATE stock_balances SET qty_on_hand = 999') = '42501');
SELECT t.check('stock ledger row cannot be edited', t.err('UPDATE inventory_ledger_entries SET delta = 100') = '42501');

-- ---------- 9. finance ----------
INSERT INTO chart_of_accounts (tenant_id, id, legal_entity_id, code, name, account_type) VALUES (:'A','c4000000-0000-0000-0000-000000000001','a1111111-0000-0000-0000-000000000001','1000','Cash','asset'),
  (:'A','c4000000-0000-0000-0000-000000000002','a1111111-0000-0000-0000-000000000001','4000','Room revenue','income');
INSERT INTO accounting_periods (tenant_id, id, legal_entity_id, during) VALUES (:'A','c5000000-0000-0000-0000-000000000001','a1111111-0000-0000-0000-000000000001','[2027-01-01,2027-02-01)');
SELECT t.check('overlapping accounting periods rejected', t.err($q$INSERT INTO accounting_periods (tenant_id,legal_entity_id,during) VALUES ('11111111-1111-1111-1111-111111111111','a1111111-0000-0000-0000-000000000001','[2027-01-15,2027-02-15)')$q$) = '23P01');
INSERT INTO journal_entries (tenant_id, id, legal_entity_id, period_id, entry_date, source_type, source_id, created_by) VALUES (:'A','c6000000-0000-0000-0000-000000000001','a1111111-0000-0000-0000-000000000001','c5000000-0000-0000-0000-000000000001','2027-01-10','invoice','d0000000-0000-0000-0000-000000000001','aaaaaaaa-0000-0000-0000-000000000001');
INSERT INTO journal_lines (tenant_id, legal_entity_id, entry_id, line_no, account_id, debit_minor) VALUES (:'A','a1111111-0000-0000-0000-000000000001','c6000000-0000-0000-0000-000000000001',1,'c4000000-0000-0000-0000-000000000001',1000);
INSERT INTO journal_lines (tenant_id, legal_entity_id, entry_id, line_no, account_id, credit_minor) VALUES (:'A','a1111111-0000-0000-0000-000000000001','c6000000-0000-0000-0000-000000000001',2,'c4000000-0000-0000-0000-000000000002',900);
SELECT t.check('unbalanced journal cannot be posted', t.err($q$UPDATE journal_entries SET status='posted', posted_at=now(), posted_by='aaaaaaaa-0000-0000-0000-000000000001' WHERE id='c6000000-0000-0000-0000-000000000001'$q$) = '23514');
UPDATE journal_lines SET credit_minor = 1000 WHERE line_no = 2;
SELECT t.check('balanced journal posts', t.err($q$UPDATE journal_entries SET status='posted', posted_at=now(), posted_by='aaaaaaaa-0000-0000-0000-000000000001' WHERE id='c6000000-0000-0000-0000-000000000001'$q$) = 'OK');
SELECT t.check('posted journal cannot change', t.err($q$UPDATE journal_entries SET memo='x' WHERE id='c6000000-0000-0000-0000-000000000001'$q$) = '42501');
SELECT t.check('posted journal lines cannot change', t.err($q$UPDATE journal_lines SET debit_minor = 5 WHERE line_no = 1$q$) = '42501');
SELECT t.check('posted journal cannot be deleted', t.err($q$DELETE FROM journal_entries$q$) = '42501');
SELECT t.check('same source cannot be journaled twice', t.err($q$INSERT INTO journal_entries (tenant_id,legal_entity_id,period_id,entry_date,source_type,source_id,status,posted_at,posted_by,created_by) VALUES ('11111111-1111-1111-1111-111111111111','a1111111-0000-0000-0000-000000000001','c5000000-0000-0000-0000-000000000001','2027-01-10','invoice','d0000000-0000-0000-0000-000000000001','posted',now(),'aaaaaaaa-0000-0000-0000-000000000001','aaaaaaaa-0000-0000-0000-000000000001')$q$) = '23505');

-- ---------- 10. loyalty ----------
INSERT INTO loyalty_programs (tenant_id, id, name, earn_rate_bps, point_value_minor) VALUES (:'A','c7000000-0000-0000-0000-000000000001','Std',100,100);
INSERT INTO loyalty_accounts (tenant_id, id, program_id, customer_id) VALUES (:'A','c8000000-0000-0000-0000-000000000001','c7000000-0000-0000-0000-000000000001','a7777777-0000-0000-0000-000000000001');
INSERT INTO loyalty_ledger_entries (tenant_id, account_id, points, kind, source_type, idempotency_key) VALUES (:'A','c8000000-0000-0000-0000-000000000001',100,'earn','order','pts-key-0001');
SELECT t.check('points earned via ledger update the balance', (SELECT points_balance FROM loyalty_accounts) = 100);
SELECT t.check('redeeming more points than owned rejected', t.err($q$INSERT INTO loyalty_ledger_entries (tenant_id,account_id,points,kind,source_type,idempotency_key) VALUES ('11111111-1111-1111-1111-111111111111','c8000000-0000-0000-0000-000000000001',-500,'redeem','reward','pts-key-0002')$q$) = '23514');
SELECT t.check('points balance cannot be edited directly', t.err('UPDATE loyalty_accounts SET points_balance = 9999') = '42501');
SELECT t.check('consent history cannot be rewritten', t.err('DELETE FROM customer_consents') = '42501');

-- ---------- 11. B still isolated after all of the above ----------
SELECT t.ctx(:'B');
SELECT t.check('tenant B sees none of A''s operational data', (SELECT count(*) FROM rooms) = 0 AND (SELECT count(*) FROM payments) = 0 AND (SELECT count(*) FROM folio_entries) = 0 AND (SELECT count(*) FROM journal_entries) = 0 AND (SELECT count(*) FROM audit_events) = 0);
SELECT t.ctx(:'A');
RESET ROLE;
DROP SCHEMA t CASCADE;
DO $$ BEGIN RAISE NOTICE 'ISOLATION TESTS: ALL PASSED'; END $$;
