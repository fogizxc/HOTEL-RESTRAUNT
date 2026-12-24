# Phase 05: Restaurant POS & QR (MONEY)

**Goal:** Floor, menu, orders, bills, split/merge, tips, room-charge, QR ordering for tables and rooms.
**Depends on:** 1, 3, 4
**Schema:** `schema/05_restaurant_pos_qr.sql` (apply with `schema/validate.sh`; add new migrations, never edit this file after it ships)
**API tags:** Floor, Menu, Orders, Bills, QR, Public QR (grep `x-phase: 5` in `openapi/openapi.yaml`)
**Screens:** `screens/phase-05.md` (rows with phase 5 in `SCREEN_MAP.csv`)

## Slices (one PR each, in order)
1. Floors/tables, table reservations (no overlap), table sessions (one active per table), transfer/merge.
2. Menu: categories, items, variants, modifiers, availability (86), outlet availability, tax code per item.
3. Orders: create/add items/void/cancel with server pricing and snapshots; idempotent create; KOT revision events to outbox.
4. Bills: generate, discount (role limits + approval), service charge toggle, tip, round-off; invoice on settle.
5. Split/merge bills with allocation trigger; payments via phase 03 (cash, online QR pay, card/UPI manual).
6. Room charge: `verifyRoomGuest` then `postBillToRoom` -> folio entry (unique source).
7. QR: destinations, token issue/rotate/revoke (hash only), resolve -> guest capability, public menu, public order, status, call staff, pay.
8. Takeaway orders; waitlist decision (SCHEMA_ADDITIONS); tips view (M06); screens + guest portal order flow.
9. Offline: connection-lost banner + in-memory draft only (D-10).

## Rules
- QR token proves location only, not identity. Capability is scoped to one destination and expires; guest endpoints cannot list other tables/rooms.
- Room charge requires verified guest AND an in-house stay for that room.
- Order prices come from `menu_items` at order time; later menu edits never change placed orders.
- Void after KOT fired needs permission + reason; discount above role limit needs approver token.
- Bill totals are recomputed server-side on every mutation; DB CHECK guards the sum.

## Done when (all must be true; paste evidence in the PR)
- [ ] `make verify` green (lint, typecheck, unit, integration, `schema/validate.sh`, OpenAPI validate, contract tests).
- [ ] Every new operation has: typed schema (no `x-contract-status: loose`), `x-permission`, authz test for each role from `rbac_matrix.csv` (allowed + denied), cross-tenant test (tenant B cannot read/modify tenant A's row -> 404).
- [ ] Every state-changing endpoint writes an audit event and is covered by an idempotency-replay test where the contract requires the header.
- [ ] Screens of this phase: all states (loading/empty/error/denied/disabled-by-plan) rendered; no CDN assets; money from minor units; Playwright journey for the main flow.
- [ ] `STATUS.md` updated; PR lists what is NOT done.
- [ ] Two waiters opening the same table: one session (409 for the other).
- [ ] Same order submitted twice (double tap) with same key: one order; different key: two (expected).
- [ ] Split bill matrix: by items, equal with odd paise, custom amounts; over-allocation rejected by DB.
- [ ] Settle bill with partial payments from multiple tenders; invoice only when fully paid.
- [ ] Room-charge twice for the same bill: second rejected; wrong-guest verification rejected; checked-out stay rejected.
- [ ] QR: revoked/rotated token fails; token for table A cannot read table B; rate limiting works; guest cannot alter prices (extra fields rejected).
- [ ] Tip is excluded from invoice tax; tip appears in payment report.
