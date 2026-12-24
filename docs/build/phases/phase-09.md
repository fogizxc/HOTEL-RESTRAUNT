# Phase 09: Finance & accounting (MONEY)

**Goal:** Chart of accounts, periods, double-entry journals, AP/AR, bank reconciliation, budgets, fixed assets, GST/financial reports.
**Depends on:** 1, 3, 8
**Schema:** `schema/09_finance_accounting.sql` (apply with `schema/validate.sh`; add new migrations, never edit this file after it ships)
**API tags:** Accounting, Bank, Budgets, Assets, Reports (grep `x-phase: 9` in `openapi/openapi.yaml`)
**Screens:** `screens/phase-09.md` (rows with phase 9 in `SCREEN_MAP.csv`)

## Slices (one PR each, in order)
1. Chart of accounts + periods (no overlap) + cost centres; posting rules (config) mapping sources to accounts.
2. Journal engine: draft, balanced post, reverse; auto-posting consumers for `invoice.finalized`, `payment.captured`, `refund.completed`, `goods.received`, `payroll.approved`, `settlement.matched` (idempotent via unique source).
3. AP bills with 3-way match, approvals; AR/corporate invoices (needs SCHEMA_ADDITIONS corporate accounts).
4. Bank accounts, statement import, reconciliation, gateway settlement reconciliation.
5. Budgets, fixed assets + depreciation job, expense claims (SCHEMA_ADDITIONS).
6. Reports: trial balance, ledger, P&L by property/cost centre, balance sheet, cash flow, GST reports; approval centre screens.

## Rules
- A posted journal is final: reverse with a new entry. Posting to a closed period is rejected; reopening a period needs step-up and audit.
- Manual journal creator != poster.
- Subledger totals (AR, AP, stock, cash) must reconcile to GL; reconciliation report is part of verify for seeded data.
- Never compute reports from mutable tables when a ledger exists.

## Done when (all must be true; paste evidence in the PR)
- [ ] `make verify` green (lint, typecheck, unit, integration, `schema/validate.sh`, OpenAPI validate, contract tests).
- [ ] Every new operation has: typed schema (no `x-contract-status: loose`), `x-permission`, authz test for each role from `rbac_matrix.csv` (allowed + denied), cross-tenant test (tenant B cannot read/modify tenant A's row -> 404).
- [ ] Every state-changing endpoint writes an audit event and is covered by an idempotency-replay test where the contract requires the header.
- [ ] Screens of this phase: all states (loading/empty/error/denied/disabled-by-plan) rendered; no CDN assets; money from minor units; Playwright journey for the main flow.
- [ ] `STATUS.md` updated; PR lists what is NOT done.
- [ ] Unbalanced journal rejected at DB and API; closed period rejected; same source cannot post twice.
- [ ] Seeded month: sum of invoices/payments/refunds equals GL revenue/cash/liability balances (test fixture asserts equality).
- [ ] Trial balance debits = credits for every period in tests.
- [ ] Bank reconciliation matches Razorpay settlements with fees as expense lines.
- [ ] GST report totals equal sum of finalized invoice tax split by CGST/SGST/IGST for the period.
