# DATABASE DESIGN

Generated from the migrated scratch database (`schema/validate.sh`); regenerate with `python3 docs/build/tools/gen_database_doc.py` after schema changes. 170 tables. PostgreSQL 16.

## Design rules (enforced by `schema/checks.sql`)
1. Tenant tables: `tenant_id` first in PK; forced RLS policy `tenant_isolation`; composite FKs `(tenant_id, x_id)`; property-scoped tables also filter on `property_id` via `app.property_scope()`.
2. Money = BIGINT `*_minor` + `currency`; no float columns. Rates = basis points. Stock/qty = NUMERIC(14,4).
3. Enums are CHECK constraints. Time = `timestamptz` (UTC); stay nights/business dates = `date`; ranges half-open (`daterange`/`tstzrange`).
4. Editable entities have `version` + `updated_at` maintained by trigger `*_ver`. Append-only tables have `*_no_mut` triggers and no UPDATE/DELETE grants.
5. Invariants live in the database where possible (EXCLUDE, CHECK, partial unique, triggers) AND in the service layer (friendly errors).
6. Runtime = `hos_app`; migrations = `hos_owner`; platform console = `hos_platform`. Global tables are allow-listed (TENANT_ISOLATION.md).

## Core relationships

```mermaid
erDiagram
  tenants ||--o{ legal_entities : has
  legal_entities ||--o{ properties : operates
  properties ||--o{ outlets : has
  properties ||--o{ room_types : sells
  room_types ||--o{ rooms : contains
  rate_plans ||--o{ room_rates : prices
  room_types ||--o{ room_type_inventory : "sellable per night"
  reservations ||--o{ reservation_rooms : books
  rooms ||--o{ room_allocations : "no overlap"
  reservations ||--o| stays : "check-in"
  stays ||--o{ folios : owns
  folios ||--o{ folio_entries : "append-only"
  outlets ||--o{ dining_tables : has
  dining_tables ||--o{ table_sessions : "1 active"
  table_sessions ||--o{ orders : places
  orders ||--o{ order_items : snapshots
  orders ||--o{ bills : "billed as"
  bills ||--o{ bill_items : "split allocation"
  bills ||--o| invoices : issues
  invoices ||--o{ invoice_lines : has
  payment_intents ||--o{ payments : captures
  payments ||--o{ payment_allocations : "applied to"
  payments ||--o{ refunds : "ceiling"
  orders ||--o{ kitchen_tickets : "per station"
  inventory_items ||--o{ inventory_ledger_entries : "append-only"
  inventory_ledger_entries ||--|| stock_balances : "trigger"
  journal_entries ||--o{ journal_lines : balanced
  customer_profiles ||--o{ reservations : books
  customer_profiles ||--o{ loyalty_accounts : earns
```

## Phase 01 Foundation  (`schema/01_foundation.sql`, 22 tables)

| table | key columns | guards (DB-enforced) | refs |
|---|---|---|---|
| audit_events | id, occurred_at, actor_user_id, actor_type, approver_user_id | TRIGGER audit_events_no_mut; TRIGGER audit_events_no_trunc | tenants |
| departments | id, property_id, code, name, status | - | properties |
| file_objects | id, property_id, storage_key, original_name, content_type | - | properties, tenants |
| idempotency_records | id, operation, key, request_hash, status | - | tenants |
| invitations | id, email, role_id, token_hash, invited_by | - | roles, users |
| legal_entities | id, legal_name, gstin, state_code, currency | - | tenants |
| membership_role_assignments | id, membership_id, role_id, scope_type, property_id | - | departments, outlets, properties, roles, tenant_memberships, |
| mfa_methods | id, user_id, method, secret_ciphertext, confirmed_at | - | users |
| mfa_recovery_codes | id, user_id, code_hash, used_at | - | users |
| otp_challenges | id, channel, destination_hash, code_hash, purpose | - | tenants |
| outbox_events | id, aggregate_type, aggregate_id, event_type, payload | - | tenants |
| outlets | id, property_id, code, name, outlet_type | - | properties |
| permissions | code, description, sensitive | - | - |
| properties | id, legal_entity_id, code, name, property_type | - | legal_entities, tenants |
| public_property_directory | public_slug, property_id | - | properties |
| role_permissions | role_id, permission_code | - | permissions, roles |
| roles | id, code, name, is_system | - | tenants |
| sessions | id, user_id, session_hash, active_tenant_id, mfa_verified_at | - | tenants, users |
| tenant_memberships | id, user_id, status, mfa_required | - | tenants, users |
| tenants | id, legal_name, display_name, status, timezone | - | - |
| user_tenants | user_id | - | tenants, users |
| users | id, email, phone, password_hash, display_name | - | - |

## Phase 02 Platform & subscription  (`schema/02_platform_subscription.sql`, 12 tables)

| table | key columns | guards (DB-enforced) | refs |
|---|---|---|---|
| announcements | id, title, body, audience, published_at | - | users |
| notification_messages | id, recipient_user_id, recipient_customer_id, channel, template_code | - | tenants |
| plan_entitlements | plan_id, feature_code, enabled, limit_value | - | plans |
| plans | id, code, name, price_minor, currency | - | - |
| platform_entitlement_overrides | feature_code, effect, limit_value, reason, set_by | - | tenants, users |
| subscription_invoices | id, subscription_id, number, amount_minor, tax_minor | TRIGGER subscription_invoices_no_mut; TRIGGER subscription_invoices_no_trunc | subscriptions, tenants |
| subscription_payment_attempts | id, invoice_id, provider, provider_payment_id, status | - | subscription_invoices |
| subscriptions | id, plan_id, status, current_period_start, current_period_end | UNIQUE-PARTIAL one_live_subscription | plans, tenants |
| support_messages | id, ticket_id, author_user_id, body, internal | - | support_tickets, users |
| support_tickets | id, subject, status, priority, opened_by | - | tenants, users |
| tenant_feature_settings | feature_code, enabled, config | - | tenants |
| usage_counters | feature_code, period_start, used | - | tenants |

## Phase 03 Billing & payments  (`schema/03_billing_payments.sql`, 16 tables)

| table | key columns | guards (DB-enforced) | refs |
|---|---|---|---|
| cash_drawers | id, property_id, outlet_id, code | - | properties |
| cash_movements | id, property_id, shift_id, kind, amount_minor | TRIGGER cash_movements_no_mut; TRIGGER cash_movements_no_trunc | cash_shifts, payments, users |
| cash_shifts | id, drawer_id, property_id, cashier_user_id, status | UNIQUE-PARTIAL one_open_shift_per_drawer; TRIGGER cash_shifts_guard | cash_drawers, users |
| day_end_closes | id, property_id, outlet_id, business_date, status | UNIQUE-PARTIAL one_close_per_day | properties, users |
| invoice_lines | id, property_id, invoice_id, line_no, description | TRIGGER invoice_lines_guard | invoices |
| invoice_series | id, legal_entity_id, fiscal_year, series, prefix | - | legal_entities |
| invoices | id, legal_entity_id, property_id, outlet_id, kind | TRIGGER invoices_guard | legal_entities, properties |
| payment_allocations | id, property_id, payment_id, target_type, target_id | UNIQUE-PARTIAL payment_alloc_once; TRIGGER payment_allocations_no_mut; TRIGGER payment_allocations_no_trunc | payments |
| payment_intents | id, property_id, source_type, source_id, amount_minor | - | properties |
| payment_provider_accounts | id, provider, account_ref, mode, secret_ref | - | tenants |
| payments | id, property_id, intent_id, cash_shift_id, tender | - | payment_intents, properties, users |
| provider_account_directory | provider, account_ref, mode | - | tenants |
| refunds | id, payment_id, amount_minor, status, reason | TRIGGER refunds_ceiling | payments, users |
| settlement_lines | id, provider, provider_settlement_id, provider_payment_id, gross_minor | - | payments |
| tax_codes | id, code, name, tax_type, rate_bps | - | tenants |
| webhook_receipts | id, provider, event_id, event_type, signature_valid | - | tenants |

## Phase 04 Hotel PMS  (`schema/04_hotel_pms.sql`, 18 tables)

| table | key columns | guards (DB-enforced) | refs |
|---|---|---|---|
| customer_profiles | id, full_name, email, phone, phone_verified_at | CHECK customer_no_self_merge | tenants |
| folio_entries | id, property_id, folio_id, entry_type, amount_minor | UNIQUE-PARTIAL folio_source_once; TRIGGER folio_entries_open; TRIGGER folio_entries_no_mut; TRIGGER folio_entries_no_trunc | folios |
| folios | id, property_id, stay_id, reservation_id, customer_id | - | reservations, stays |
| group_block_rooms | block_id, room_type_id, rooms_blocked, rooms_picked_up | - | group_blocks, room_types |
| group_blocks | id, property_id, code, name, contact_customer_id | - | customer_profiles, properties |
| guest_documents | id, customer_id, stay_id, doc_type, number_ciphertext | - | customer_profiles, file_objects |
| hotel_service_requests | id, property_id, stay_id, category, details | - | stays |
| night_audits | id, property_id, business_date, status, run_by | - | properties |
| rate_plans | id, property_id, code, name, meal_plan | - | properties |
| reservation_rooms | id, property_id, reservation_id, room_type_id, room_id | - | reservations, room_allocations, room_types, rooms |
| reservation_status_history | id, property_id, reservation_id, from_status, to_status | TRIGGER reservation_status_history_no_mut; TRIGGER reservation_status_history_no_trunc | reservations |
| reservations | id, property_id, reference, customer_id, group_block_id | - | customer_profiles, group_blocks, properties, rate_plans |
| room_allocations | id, property_id, room_id, during, kind | EXCLUDE no_room_double_booking | rooms |
| room_rates | property_id, rate_plan_id, room_type_id, rate_date, price_minor | - | rate_plans, room_types |
| room_type_inventory | property_id, room_type_id, inv_date, total, sold | CHECK no_overbooking | room_types |
| room_types | id, property_id, code, name, max_adults | - | properties |
| rooms | id, property_id, room_type_id, room_number, floor | - | room_types |
| stays | id, property_id, reservation_id, room_id, customer_id | UNIQUE-PARTIAL one_inhouse_stay_per_room | customer_profiles, reservations, rooms |

## Phase 05 Restaurant POS & QR  (`schema/05_restaurant_pos_qr.sql`, 19 tables)

| table | key columns | guards (DB-enforced) | refs |
|---|---|---|---|
| bill_items | id, property_id, bill_id, order_item_id, amount_minor | TRIGGER bill_items_alloc | bills, order_items |
| bills | id, property_id, outlet_id, table_session_id, order_id | - | invoices, orders, outlets, table_sessions |
| dining_tables | id, property_id, outlet_id, floor_id, code | - | floors, outlets |
| floors | id, property_id, outlet_id, name, layout | - | outlets |
| menu_categories | id, outlet_id, name, sort_order, station_hint | - | outlets |
| menu_item_modifier_groups | item_id, group_id | - | menu_items, modifier_groups |
| menu_item_variants | id, item_id, name, price_minor | - | menu_items |
| menu_items | id, outlet_id, category_id, name, description | - | menu_categories, outlets, recipes |
| modifier_groups | id, outlet_id, name, min_select, max_select | - | outlets |
| modifier_options | id, group_id, name, price_minor | - | modifier_groups |
| order_items | id, order_id, outlet_id, item_id, item_name | - | menu_items, orders |
| orders | id, property_id, outlet_id, channel, table_session_id | - | customer_profiles, outlets, qr_sessions, stays, table_sessio |
| outlet_item_availability | item_id, available, reason | - | menu_items |
| qr_destinations | id, property_id, outlet_id, destination_type, table_id | - | dining_tables, properties, rooms |
| qr_scan_events | id, token_id, scanned_at, outcome, device_class | TRIGGER qr_scan_events_no_mut; TRIGGER qr_scan_events_no_trunc | qr_tokens |
| qr_sessions | id, destination_id, table_session_id, stay_id, customer_id | - | customer_profiles, qr_destinations |
| qr_tokens | id, destination_id, token_hash, token_version, status | UNIQUE-PARTIAL one_active_token_per_destination | qr_destinations |
| table_reservations | id, property_id, outlet_id, table_id, customer_id | EXCLUDE no_table_double_booking | customer_profiles, dining_tables |
| table_sessions | id, property_id, outlet_id, table_id, status | UNIQUE-PARTIAL one_active_session_per_table | dining_tables |

## Phase 06 Kitchen display  (`schema/06_kitchen_kds.sql`, 5 tables)

| table | key columns | guards (DB-enforced) | refs |
|---|---|---|---|
| kitchen_stations | id, property_id, outlet_id, code, name | - | outlets |
| kitchen_ticket_events | id, outlet_id, ticket_id, event_type, actor_user_id | TRIGGER kitchen_ticket_events_no_mut; TRIGGER kitchen_ticket_events_no_trunc | kitchen_tickets |
| kitchen_ticket_items | id, outlet_id, ticket_id, order_item_id, quantity | - | kitchen_tickets, order_items |
| kitchen_tickets | id, property_id, outlet_id, order_id, station_id | - | kitchen_stations, orders, outlets |
| kot_routing_rules | id, outlet_id, category_id, item_id, station_id | - | kitchen_stations, menu_categories, menu_items |

## Phase 07 Housekeeping & maintenance  (`schema/07_housekeeping_maintenance.sql`, 6 tables)

| table | key columns | guards (DB-enforced) | refs |
|---|---|---|---|
| assets | id, property_id, code, name, location_label | - | properties, rooms |
| housekeeping_tasks | id, property_id, room_id, task_type, status | - | rooms |
| inspection_records | id, property_id, room_id, asset_id, inspector_id | - | properties |
| lost_found_items | id, property_id, room_id, description, found_at | - | properties |
| maintenance_requests | id, property_id, room_id, asset_id, title | - | assets, rooms |
| preventive_maintenance_plans | id, property_id, asset_id, interval_days, next_due | - | assets |

## Phase 08 Inventory & procurement  (`schema/08_inventory_procurement.sql`, 20 tables)

| table | key columns | guards (DB-enforced) | refs |
|---|---|---|---|
| goods_receipt_lines | id, grn_id, po_line_id, qty_received, qty_rejected | - | goods_receipts, purchase_order_lines |
| goods_receipts | id, property_id, po_id, location_id, supplier_invoice_no | - | purchase_orders, stock_locations |
| inventory_items | id, sku, name, base_uom_id, track_expiry | - | units_of_measure |
| inventory_ledger_entries | id, property_id, item_id, location_id, batch_id | TRIGGER ledger_apply; TRIGGER inventory_ledger_entries_no_mut; TRIGGER inventory_ledger_entries_no_trunc | inventory_items, stock_batches, stock_locations |
| purchase_order_lines | id, po_id, item_id, qty_ordered, unit_cost_minor | - | inventory_items, purchase_orders |
| purchase_orders | id, property_id, supplier_id, po_number, status | - | properties, suppliers |
| purchase_requisitions | id, property_id, status, requested_by, approved_by | - | properties |
| recipe_ingredients | recipe_version_id, item_id, qty, uom_id, wastage_pct_bps | - | inventory_items, recipe_versions |
| recipe_versions | id, recipe_id, version_no, effective_from | - | recipes |
| recipes | id, name, menu_item_id, yield_qty, status | - | menu_items |
| stock_balances | item_id, location_id, batch_key, property_id, qty_on_hand | CHECK no_negative_stock | inventory_items, stock_locations |
| stock_batches | id, item_id, batch_no, expiry_date, received_on | - | inventory_items |
| stock_count_lines | count_id, item_id, system_qty, counted_qty | - | inventory_items, stock_counts |
| stock_counts | id, location_id, status, counted_by, approved_by | - | stock_locations |
| stock_locations | id, property_id, outlet_id, code, name | - | properties |
| stock_transfers | id, from_location_id, to_location_id, status, idempotency_key | - | stock_locations |
| suppliers | id, name, gstin, phone, email | - | - |
| unit_conversions | item_id, from_uom_id, to_uom_id, factor | - | units_of_measure |
| units_of_measure | id, code, name, decimals | - | - |
| wastage_records | id, property_id, item_id, location_id, qty | - | inventory_items, stock_locations |

## Phase 09 Finance  (`schema/09_finance_accounting.sql`, 12 tables)

| table | key columns | guards (DB-enforced) | refs |
|---|---|---|---|
| accounting_periods | id, legal_entity_id, during, status, closed_by | EXCLUDE no_overlapping_periods | legal_entities |
| ap_bills | id, legal_entity_id, supplier_id, po_id, grn_id | - | goods_receipts, journal_entries, purchase_orders, suppliers |
| asset_depreciation_entries | id, asset_id, period_id, amount_minor, journal_entry_id | TRIGGER asset_depreciation_entries_no_mut; TRIGGER asset_depreciation_entries_no_trunc | fixed_assets |
| bank_accounts | id, legal_entity_id, label, account_last4, gl_account_id | - | legal_entities |
| bank_statement_lines | id, bank_account_id, txn_date, amount_minor, narration | - | bank_accounts |
| budgets | id, legal_entity_id, fiscal_year, cost_centre_id, account_id | - | chart_of_accounts |
| chart_of_accounts | id, legal_entity_id, code, name, account_type | - | legal_entities |
| cost_centres | id, code, name, property_id | - | properties |
| fixed_assets | id, legal_entity_id, name, cost_minor, acquired_on | - | legal_entities |
| journal_entries | id, legal_entity_id, period_id, entry_date, status | UNIQUE-PARTIAL journal_source_once; TRIGGER journal_entries_guard | accounting_periods |
| journal_lines | id, legal_entity_id, entry_id, line_no, account_id | TRIGGER journal_lines_guard | chart_of_accounts, cost_centres, journal_entries, properties |
| reconciliation_matches | id, statement_line_id, journal_line_id, settlement_line_id, matched_by | - | bank_statement_lines, journal_lines, settlement_lines |

## Phase 10 CRM & loyalty  (`schema/10_crm_loyalty_guest.sql`, 16 tables)

| table | key columns | guards (DB-enforced) | refs |
|---|---|---|---|
| campaign_deliveries | id, campaign_id, customer_id, status, consent_checked_at | - | campaigns, customer_profiles |
| campaigns | id, name, channel, segment_id, template_code | - | segments |
| complaints | id, property_id, customer_id, summary, status | - | customer_profiles |
| customer_consents | id, customer_id, purpose, granted, notice_version | TRIGGER customer_consents_no_mut; TRIGGER customer_consents_no_trunc | customer_profiles |
| customer_identity_links | id, customer_id, identity_type, identity_hash, verified_at | - | customer_profiles |
| customer_memberships | id, customer_id, plan_id, starts_on, ends_on | - | customer_profiles, membership_plans |
| customer_preferences | customer_id, preferences | - | customer_profiles |
| data_subject_requests | id, customer_id, request_type, status, received_at | - | customer_profiles |
| feedback_records | id, property_id, customer_id, source_type, source_id | - | customer_profiles, properties |
| loyalty_accounts | id, program_id, customer_id, tier, points_balance | CHECK no_negative_points | customer_profiles, loyalty_programs |
| loyalty_ledger_entries | id, account_id, points, kind, source_type | TRIGGER loyalty_apply; TRIGGER loyalty_ledger_entries_no_mut; TRIGGER loyalty_ledger_entries_no_trunc | loyalty_accounts |
| loyalty_programs | id, name, earn_rate_bps, point_value_minor, expiry_days | - | - |
| membership_plans | id, name, price_minor, benefits, status | - | - |
| reward_catalogue | id, name, points_cost, status | - | - |
| reward_redemptions | id, account_id, reward_id, ledger_entry_id, status | - | loyalty_accounts, loyalty_ledger_entries, reward_catalogue |
| segments | id, name, rule | - | - |

## Phase 11 HR  (`schema/11_hr_workforce.sql`, 16 tables)

| table | key columns | guards (DB-enforced) | refs |
|---|---|---|---|
| attendance_records | id, employee_id, property_id, event_type, at | TRIGGER attendance_records_no_mut; TRIGGER attendance_records_no_trunc | employees |
| designations | id, name | - | - |
| employee_documents | id, employee_id, doc_type, file_id, delete_after | - | employees, file_objects |
| employee_shifts | id, employee_id, property_id, during, status | EXCLUDE no_overlapping_shifts | employees, properties |
| employees | id, user_id, employee_code, full_name, property_id | - | departments, designations, properties, users |
| leave_balances | employee_id, policy_id, year, balance_days | CHECK no_negative_leave | employees, leave_policies |
| leave_policies | id, name, annual_days | - | - |
| leave_requests | id, employee_id, policy_id, from_date, to_date | - | employees, leave_policies |
| pay_components | id, code, name, kind | - | - |
| payroll_lines | id, run_id, employee_id, gross_minor, deductions_minor | - | employees, payroll_runs |
| payroll_runs | id, legal_entity_id, period_month, status, prepared_by | - | legal_entities |
| payslips | id, payroll_line_id, file_id, issued_at | TRIGGER payslips_no_mut; TRIGGER payslips_no_trunc | file_objects, payroll_lines |
| performance_reviews | id, employee_id, reviewer_id, period, score | - | employees |
| salary_structures | id, employee_id, effective_from, components | - | employees |
| shift_templates | id, name, start_time, end_time | - | - |
| training_records | id, employee_id, course, completed_on, expires_on | - | employees |

## Phase 12 Reports/BI/integrations  (`schema/12_reports_bi_hardening.sql`, 8 tables)

| table | key columns | guards (DB-enforced) | refs |
|---|---|---|---|
| api_clients | id, name, key_hash, scopes, status | - | - |
| export_jobs | id, requested_by, report_code, params, status | - | file_objects, users |
| import_jobs | id, requested_by, import_type, file_id, status | - | file_objects, users |
| integration_connections | id, provider, kind, secret_ref, config | - | - |
| metric_definitions | code, name, definition, owner_domain | - | - |
| metric_snapshots | id, metric_code, property_id, business_date, value_numeric | - | properties |
| saved_dashboards | id, owner_user_id, name, definition, shared | - | users |
| scheduled_reports | id, report_code, cron, recipients, format | - | users |
