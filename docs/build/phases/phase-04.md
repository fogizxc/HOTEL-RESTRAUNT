# Phase 04: Hotel PMS & guest booking (MONEY)

**Goal:** Rooms, rates, availability, reservations, stays, folios, night audit, group blocks, public booking.
**Depends on:** 1, 3
**Schema:** `schema/04_hotel_pms.sql` (apply with `schema/validate.sh`; add new migrations, never edit this file after it ships)
**API tags:** Hotel Setup, Reservations, Stays, Folios, Customers, Groups, Night Audit, Service, Public Booking (grep `x-phase: 4` in `openapi/openapi.yaml`)
**Screens:** `screens/phase-04.md` (rows with phase 4 in `SCREEN_MAP.csv`)

## Slices (one PR each, in order)
1. Room types, rooms, rate plans, nightly rates/restrictions (bulk set), inventory calendar + overbook limit (M07).
2. Availability search + `quoteReservation` (server pricing, restrictions: min stay, closed, capacity).
3. Customers (create/merge request/search), guest documents (encrypted number, retention date).
4. Create/modify/cancel reservation: inventory counters + `room_allocations` in one transaction; holds with expiry; policy snapshot; status history.
5. Deposit flow: payment link/intent via phase 03, `pending_payment -> confirmed`; expiry job releases inventory.
6. Room assignment/move, check-in (ID verified), stay + master folio creation, extend stay, check-out with folio settlement and invoice.
7. Folio: charges, adjustments (approval), transfers, split folios; room-charge posting API used by phase 05.
8. Night audit: post nightly room + tax, no-show handling, advance business date, report.
9. Group blocks (cutoff, pickup, release); walk-in wizard; service requests; room-service QR admin hooks.
10. Public booking: availability, OTP, create reservation, pay deposit, manage/cancel (M08).

## Rules
- Room availability = `room_type_inventory` (sellable count) AND `room_allocations` (exclusion). Both must succeed in one transaction.
- Half-open ranges: checkout day frees the room for the next arrival.
- Overbooking only via explicit `overbook_limit` set by a user with `hotel.inventory.manage`; audited.
- Rates/price/total never accepted from clients; modifications are re-priced from current or snapshotted rates per policy.
- Every folio entry carries `source_domain/source_id` + idempotency key; night audit is re-runnable without double posting.
- ID document numbers: encrypted at rest, masked in UI, downloads audited, `delete_after` set; not collected unless the property setting requires it (retention table in DECISIONS.md, REVIEW).

## Done when (all must be true; paste evidence in the PR)
- [ ] `make verify` green (lint, typecheck, unit, integration, `schema/validate.sh`, OpenAPI validate, contract tests).
- [ ] Every new operation has: typed schema (no `x-contract-status: loose`), `x-permission`, authz test for each role from `rbac_matrix.csv` (allowed + denied), cross-tenant test (tenant B cannot read/modify tenant A's row -> 404).
- [ ] Every state-changing endpoint writes an audit event and is covered by an idempotency-replay test where the contract requires the header.
- [ ] Screens of this phase: all states (loading/empty/error/denied/disabled-by-plan) rendered; no CDN assets; money from minor units; Playwright journey for the main flow.
- [ ] `STATUS.md` updated; PR lists what is NOT done.
- [ ] 50 parallel bookings for the last room of a type: exactly one succeeds; others get 409 `inventory_unavailable`; counters and allocations agree (consistency query in the test).
- [ ] Two parallel assign-room calls to one room/overlapping dates: one wins.
- [ ] Cancel/no-show fee tests per policy snapshot (free window boundary, late, no-show, deposit retention + refund remainder).
- [ ] Night audit run twice posts once; shortening/extension after audit handled.
- [ ] Check-out with non-zero folio blocked unless permitted option; invoice issued with correct tax split.
- [ ] Public booking: OTP required, rate-limited; guest cannot read other guests' reservations (IDOR test).
- [ ] Deposit expiry releases inventory exactly once.
