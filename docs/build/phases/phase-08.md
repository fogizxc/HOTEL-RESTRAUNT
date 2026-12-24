# Phase 08: Inventory & procurement (MONEY)

**Goal:** Items, stock ledger, recipes/consumption, wastage, counts, transfers, suppliers, PO, GRN.
**Depends on:** 1, 5
**Schema:** `schema/08_inventory_procurement.sql` (apply with `schema/validate.sh`; add new migrations, never edit this file after it ships)
**API tags:** Inventory, Recipes, Procurement (grep `x-phase: 8` in `openapi/openapi.yaml`)
**Screens:** `screens/phase-08.md` (rows with phase 8 in `SCREEN_MAP.csv`)

## Slices (one PR each, in order)
1. Units, conversions, items, locations, suppliers.
2. Stock ledger service (append-only) + balances trigger, FEFO batch selection, weighted-average cost.
3. Goods receipt against PO (partial, rejected qty, batches), supplier returns.
4. Requisitions -> PO -> approval (maker-checker) -> send; stock transfers; physical counts with approval.
5. Recipes/BOM versions; consumption on `order.settled` (idempotent); wastage; stock valuation/COGS reports; reorder suggestions (level-based).
6. Mobile scanner screen; central item master; par planner (level-based only).

## Rules
- All stock changes go through the ledger with `idempotency_key`; `stock_balances` is written only by the trigger.
- Issue/consume that would make stock negative fails with `insufficient_stock`; UI offers adjust-with-approval, not silent override.
- Costing: weighted average recomputed on receipt in the same transaction; valuation never edited by hand.
- PO creator != approver; GRN cannot exceed ordered qty + tolerance (setting).

## Done when (all must be true; paste evidence in the PR)
- [ ] `make verify` green (lint, typecheck, unit, integration, `schema/validate.sh`, OpenAPI validate, contract tests).
- [ ] Every new operation has: typed schema (no `x-contract-status: loose`), `x-permission`, authz test for each role from `rbac_matrix.csv` (allowed + denied), cross-tenant test (tenant B cannot read/modify tenant A's row -> 404).
- [ ] Every state-changing endpoint writes an audit event and is covered by an idempotency-replay test where the contract requires the header.
- [ ] Screens of this phase: all states (loading/empty/error/denied/disabled-by-plan) rendered; no CDN assets; money from minor units; Playwright journey for the main flow.
- [ ] `STATUS.md` updated; PR lists what is NOT done.
- [ ] 50 parallel issues of the last 10 units: stock never negative, sum of ledger = balance.
- [ ] Receipt replay (same idempotency key) posts once.
- [ ] Recipe consumption for a settled order posts once, even if the event is redelivered; voided order reverses consumption.
- [ ] Count approval posts adjustments equal to variance; ledger rows immutable (test UPDATE/DELETE as app role).
- [ ] FEFO picks earliest expiry first; expired batches blocked from issue.
