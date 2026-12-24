# Phase 06: Kitchen display

**Goal:** KDS boards, routing, ticket lifecycle, SLA, expo, alerts.
**Depends on:** 1, 5
**Schema:** `schema/06_kitchen_kds.sql` (apply with `schema/validate.sh`; add new migrations, never edit this file after it ships)
**API tags:** Kitchen (grep `x-phase: 6` in `openapi/openapi.yaml`)
**Screens:** `screens/phase-06.md` (rows with phase 6 in `SCREEN_MAP.csv`)

## Slices (one PR each, in order)
1. Stations, routing rules (category/item -> station, course), display devices (SCHEMA_ADDITIONS: `display_devices`).
2. Ticket creation from order events (per station per revision), ticket items, events log.
3. Ticket transitions (acknowledge, prepare, ready, served, cancel), refire with reason, recall.
4. SSE stream + reconnect/refetch; station board, expo/pass, my-station, item unavailability -> menu availability.
5. SLA settings, delayed/escalation alerts, kitchen analytics (read-only), handoff/pickup screen.

## Rules
- Tickets are derived; the order is the source of truth. Cancelling an order item cancels/amends its ticket item with an event.
- Kitchen roles see tickets of their outlet/stations only (property/outlet scope).
- State transitions are monotonic except explicit recall/refire (audited).

## Done when (all must be true; paste evidence in the PR)
- [ ] `make verify` green (lint, typecheck, unit, integration, `schema/validate.sh`, OpenAPI validate, contract tests).
- [ ] Every new operation has: typed schema (no `x-contract-status: loose`), `x-permission`, authz test for each role from `rbac_matrix.csv` (allowed + denied), cross-tenant test (tenant B cannot read/modify tenant A's row -> 404).
- [ ] Every state-changing endpoint writes an audit event and is covered by an idempotency-replay test where the contract requires the header.
- [ ] Screens of this phase: all states (loading/empty/error/denied/disabled-by-plan) rendered; no CDN assets; money from minor units; Playwright journey for the main flow.
- [ ] `STATUS.md` updated; PR lists what is NOT done.
- [ ] Order with items for 2 stations -> 2 tickets; adding an item creates revision, not duplicates.
- [ ] Replay of the same outbox event creates no duplicate ticket.
- [ ] SSE client disconnect/reconnect receives no gaps (state refetch) in an automated test.
- [ ] Ticket age metric exported; delayed-order alert fires in test with frozen clock.
