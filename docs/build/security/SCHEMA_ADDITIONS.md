# SCHEMA ADDITIONS (screens/specs need these; schema does not have them yet)

Add as a NEW migration in the named phase, with `app.protect`, composite FKs and `checks.sql` green. Do not build the dependent screen first. "Owner decision" items must be answered before work.

| # | Table / change | Phase | Needed by | Minimal shape and invariants | Owner decision |
|---|---|---|---|---|---|
| A1 | `waitlist_entries` | 5 | `reservations_waitlist` | tenant, outlet, customer?, party_size, quoted_wait_min, status(waiting,seated,left,cancelled), created_at | keep waitlist in v1? |
| A2 | `display_devices` | 6 | `display_device_configuration` | tenant, outlet, station_id, label, token_hash, last_seen_at, status | no |
| A3 | `incident_reports` | 7 | `property_incident_reports` | tenant, property, category, severity, description, reported_by, status; restricted visibility | no |
| A4 | `checklist_templates`, `checklist_runs` | 7 | cleaning schedules/checklists | template items jsonb versioned; run per task with results | no |
| A5 | `expense_claims`, `expense_claim_lines` | 9 | operational expenses | employee, status(draft,submitted,approved,paid), approver != claimant, receipt file ids | no |
| A6 | `corporate_accounts` (+ credit terms) | 10/9 | CRM corporate accounts, AR | tenant, name, gstin, credit_limit_minor, terms_days, billing contact; link customers; folio `bill_to_company` | yes: credit limits in v1? |
| A7 | `promotions`, `coupons`, `coupon_redemptions` | 10/5 | promotions, POS discounts | rule jsonb, validity range, usage caps; redemption append-only, unique per bill; reuse in POS discount | yes: scope |
| A8 | `tip_allocations` | 5 | tips view (M06) | bill/payment, employee/pool, amount; append-only | yes: pooling rules |
| A9 | `posting_rules` | 9 | auto journals | source_type -> debit/credit account mapping per legal entity, effective dates | no |
| A10 | `survey_*` | deferred | crm_14 | out of v1 | defer |
| A11 | `job_openings`, `candidates`, `offboarding_cases` | deferred | hr_11, hr_12 | out of v1 except offboarding checklist | defer |
| A12 | `delivery_orders` (partner ids, ETA) | deferred | takeaway_delivery | out of v1 | defer |
| A13 | `catalogue_items` (folio charge catalogue: minibar, laundry, extras with tax code and price) | 4 | folio charges (`catalogue_code`) | tenant, property, code, name, price_minor, tax_code, active | no (required by `postFolioCharge`) |
| A14 | `room_pins` or stay verification secret | 4/5 | room QR verification | stay_id, pin_hash, expires_at | no |
| A15 | `approval_tokens` for discounts/voids/adjustments | 3/5 | manager approvals | approver, scope, expires_at, single use | no |
| A16 | `holiday_calendar` | 11 | leave/roster | tenant, date, name | no |
| A17 | `tenant_settings` (typed key/value: thresholds, round-off, grievance officer, ID collection flag) | 1 | many | key, value jsonb, updated_by; validated by schema per key | no |
| A18 | `sequences` for human references (reservation reference, PO number, ticket no) per property | 1/4 | references | gapless not required; unique per tenant | no |

Note: A13, A14, A15, A17, A18 are required by operations already in `openapi.yaml`; add them in the earliest phase listed.
