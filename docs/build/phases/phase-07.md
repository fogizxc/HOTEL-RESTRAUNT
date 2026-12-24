# Phase 07: Housekeeping & maintenance

**Goal:** Room cleaning workflow, inspections, maintenance, assets, lost & found.
**Depends on:** 1, 4
**Schema:** `schema/07_housekeeping_maintenance.sql` (apply with `schema/validate.sh`; add new migrations, never edit this file after it ships)
**API tags:** Housekeeping, Maintenance (grep `x-phase: 7` in `openapi/openapi.yaml`)
**Screens:** `screens/phase-07.md` (rows with phase 7 in `SCREEN_MAP.csv`)

## Slices (one PR each, in order)
1. Housekeeping board + tasks (generated on check-out/stayover), assign/start/complete/inspect, room condition transitions.
2. Out-of-order/maintenance blocks create `room_allocations` (kind=block) so availability respects them.
3. Maintenance requests, work orders, assets, preventive plans (due job), inspection history.
4. Mobile screens (housekeeper, technician), shift handover, linen/laundry requests (inventory items), lost & found, incident reports (SCHEMA_ADDITIONS).

## Rules
- Room condition changes only through task/condition endpoints; check-in requires `clean` or `inspected` (property setting).
- Setting a room OOO that conflicts with a booking returns the conflicting reservations for the manager to resolve.

## Done when (all must be true; paste evidence in the PR)
- [ ] `make verify` green (lint, typecheck, unit, integration, `schema/validate.sh`, OpenAPI validate, contract tests).
- [ ] Every new operation has: typed schema (no `x-contract-status: loose`), `x-permission`, authz test for each role from `rbac_matrix.csv` (allowed + denied), cross-tenant test (tenant B cannot read/modify tenant A's row -> 404).
- [ ] Every state-changing endpoint writes an audit event and is covered by an idempotency-replay test where the contract requires the header.
- [ ] Screens of this phase: all states (loading/empty/error/denied/disabled-by-plan) rendered; no CDN assets; money from minor units; Playwright journey for the main flow.
- [ ] `STATUS.md` updated; PR lists what is NOT done.
- [ ] Check-out generates a cleaning task once; room goes dirty -> clean -> inspected through allowed transitions only.
- [ ] OOO block over an existing booking is rejected (exclusion constraint), over free dates accepted and removes sellable count.
- [ ] PM plan generates one work order per due date.
