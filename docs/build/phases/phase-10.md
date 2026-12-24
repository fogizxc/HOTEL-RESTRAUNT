# Phase 10: CRM, loyalty, guest portal

**Goal:** Customer 360, consent, loyalty, memberships, campaigns, feedback, privacy requests, guest self-service.
**Depends on:** 1, 3, 4, 5
**Schema:** `schema/10_crm_loyalty_guest.sql` (apply with `schema/validate.sh`; add new migrations, never edit this file after it ships)
**API tags:** CRM, Loyalty, Marketing, Feedback, Privacy, Guest Portal (grep `x-phase: 10` in `openapi/openapi.yaml`)
**Screens:** `screens/phase-10.md` (rows with phase 10 in `SCREEN_MAP.csv`)

## Slices (one PR each, in order)
1. Customer 360 + identity links + human-reviewed merge workflow; duplicate detection by verified identifiers only.
2. Consent capture (append-only), preference center, per-channel marketing consent check helper used by every send.
3. Loyalty programs, earn on `invoice.finalized`/`payment.captured` (idempotent), redeem, adjust (approval), expiry job; rewards; memberships and renewals.
4. Segments, campaigns (send through outbox, consent re-check per recipient), feedback, complaints/cases.
5. Privacy requests console (M11): access, correction, erasure (anonymise, keep legally required records), grievance, due dates.
6. Guest portal screens: account, stays, loyalty, consents, data requests; promotions/coupons and corporate accounts per SCHEMA_ADDITIONS (decide with owner).

## Rules
- Marketing sends need current consent for that channel; transactional messages (booking, receipt) do not.
- Merge never automatic on name; requires verified phone/email match and a reviewer; keeps an unmerge trail.
- Erasure replaces PII with tombstones, keeps invoices (legal) with minimal buyer data, removes marketing profile and ID documents unless retention duty applies.

## Done when (all must be true; paste evidence in the PR)
- [ ] `make verify` green (lint, typecheck, unit, integration, `schema/validate.sh`, OpenAPI validate, contract tests).
- [ ] Every new operation has: typed schema (no `x-contract-status: loose`), `x-permission`, authz test for each role from `rbac_matrix.csv` (allowed + denied), cross-tenant test (tenant B cannot read/modify tenant A's row -> 404).
- [ ] Every state-changing endpoint writes an audit event and is covered by an idempotency-replay test where the contract requires the header.
- [ ] Screens of this phase: all states (loading/empty/error/denied/disabled-by-plan) rendered; no CDN assets; money from minor units; Playwright journey for the main flow.
- [ ] `STATUS.md` updated; PR lists what is NOT done.
- [ ] Consent withdrawn -> next campaign excludes the customer (test with queued campaign).
- [ ] Earn/redeem replay posts once; balance never negative (DB).
- [ ] Erasure test: PII gone from customer, notes, documents, search index; invoices retained; audit event kept without PII.
- [ ] Guest portal user can only read/modify own data (IDOR suite).
