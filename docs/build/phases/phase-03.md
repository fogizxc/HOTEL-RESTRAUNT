# Phase 03: Billing & payments (MONEY)

**Goal:** Tax codes, invoices, Razorpay payments, refunds, cash drawer, day-end, settlements. Everything that moves money later calls this module.
**Depends on:** 1, 2
**Schema:** `schema/03_billing_payments.sql` (apply with `schema/validate.sh`; add new migrations, never edit this file after it ships)
**API tags:** Tax, Invoices, Payments, Webhooks, Cash, Day End, Settlements, Reports (grep `x-phase: 3` in `openapi/openapi.yaml`)
**Screens:** `screens/phase-03.md` (rows with phase 3 in `SCREEN_MAP.csv`)

## Slices (one PR each, in order)
1. Tax codes + invoice series admin; tax engine library (pure functions, table-driven tests incl. rounding, CGST/SGST/IGST, service charge, discount allocation).
2. Invoice draft -> finalize (gapless number) -> PDF; credit/debit notes; immutability trigger exercised via API.
3. Razorpay adapter behind an interface (mock + real): create order, fetch payment, refund, signature verification helpers (BILLING.md section 5).
4. Payment intents + checkout confirm + intent expiry job; payments + allocations.
5. Webhook endpoint (raw body, signature, dedupe, tenant resolution, mismatch handling, out-of-order handling) + exceptions queue (M02).
6. Refund request/approve/reject, gateway refund call, ceiling enforcement, cash refund path (M01).
7. Cash drawers, shifts (open, movements, blind close, variance approval), manual tenders (cash, pos_card, upi_manual).
8. Day-end close + reopen (M05); settlement import + matching; payment reports; GST summary export.
9. Gateway settings page (M03), restaurant invoices list (M04), invoices/payments/cash screens.

## Rules
- Never mark anything paid from a browser call. Only verified webhook or server-side gateway fetch may set `captured`.
- Compare signatures in constant time on the raw bytes; reject if the header is missing.
- Amount/currency/order must equal the intent or the event is rejected and alerted.
- Refund requester != approver; approval needs step-up; refund amounts validated by DB trigger as well as service.
- Invoice finalisation, number assignment and ledger/folio posting are one transaction.
- Test-mode keys refused when `APP_ENV=production`; secrets only via secret manager reference.
- Log provider ids and our ids only. No card/UPI-VPA/customer contact in logs or audit payloads.

## Done when (all must be true; paste evidence in the PR)
- [ ] `make verify` green (lint, typecheck, unit, integration, `schema/validate.sh`, OpenAPI validate, contract tests).
- [ ] Every new operation has: typed schema (no `x-contract-status: loose`), `x-permission`, authz test for each role from `rbac_matrix.csv` (allowed + denied), cross-tenant test (tenant B cannot read/modify tenant A's row -> 404).
- [ ] Every state-changing endpoint writes an audit event and is covered by an idempotency-replay test where the contract requires the header.
- [ ] Screens of this phase: all states (loading/empty/error/denied/disabled-by-plan) rendered; no CDN assets; money from minor units; Playwright journey for the main flow.
- [ ] `STATUS.md` updated; PR lists what is NOT done.
- [ ] Tax table tests: >= 40 cases (rates, bands, rounding, odd-paise splits, inter/intra-state, discount allocation) all pass; the sum of line taxes equals invoice tax exactly.
- [ ] 50 parallel `finalizeInvoice` calls on one series -> numbers 1..50, no gaps, no duplicates.
- [ ] Webhook suite passes: bad signature, replay, out-of-order, amount mismatch, unknown order, tampered body, missing header.
- [ ] Parallel refunds exceeding the payment amount: exactly the allowed ones succeed.
- [ ] Checkout callback with tampered signature rejected; valid callback alone does not mark captured until the gateway fetch confirms.
- [ ] Cash shift: variance needs reason; closed shift immutable (API + DB); one open shift per drawer.
- [ ] Day-end refuses with open shift/pending intent; succeeds otherwise; reopen audited.
- [ ] Razorpay test-mode end-to-end (UPI + card test credentials) recorded in the PR; settlement import matches the test payments.
