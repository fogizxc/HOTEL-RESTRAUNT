# Phase 12: Reports, BI, integrations, hardening

**Goal:** Reports/BI, scheduled/export/import, API clients, channel-manager adapter, production hardening.
**Depends on:** 1-11
**Schema:** `schema/12_reports_bi_hardening.sql` (apply with `schema/validate.sh`; add new migrations, never edit this file after it ships)
**API tags:** Reports, Exports, Imports, Integrations (grep `x-phase: 12` in `openapi/openapi.yaml`)
**Screens:** `screens/phase-12.md` (rows with phase 12 in `SCREEN_MAP.csv`)

## Slices (one PR each, in order)
1. Metric definitions + snapshot job (occupancy, ADR, RevPAR, F&B sales, COGS, labour %, cash variance); dashboards/saved reports/schedules from the catalogue.
2. Exports with justification, approval for large PII exports, expiring signed URLs; imports with dry-run, error report, apply with step-up.
3. API clients (hashed keys, scopes, rotate) and integration connections; channel-manager adapter interface + one adapter behind a flag (M10).
4. BI screens (14) and cross-property comparison; data-quality screen; forecasting screen shows trailing averages only (D-29).
5. Hardening: load test, backup/restore drill, DR runbook run, pen-test fixes, rate-limit tuning, dependency/SAST/DAST in CI, security regression suite, observability dashboards and alerts, data-retention jobs (`purge_expired`, ID docs, webhook receipts).

## Rules
- Reports read from ledgers/snapshots with the same RLS role; read replica uses `hos_app`.
- Exports respect property scope and role; PII columns excluded unless `reports.exports.create` + justification.
- Imports never write directly to ledgers; they call the same services as the UI.

## Done when (all must be true; paste evidence in the PR)
- [ ] `make verify` green (lint, typecheck, unit, integration, `schema/validate.sh`, OpenAPI validate, contract tests).
- [ ] Every new operation has: typed schema (no `x-contract-status: loose`), `x-permission`, authz test for each role from `rbac_matrix.csv` (allowed + denied), cross-tenant test (tenant B cannot read/modify tenant A's row -> 404).
- [ ] Every state-changing endpoint writes an audit event and is covered by an idempotency-replay test where the contract requires the header.
- [ ] Screens of this phase: all states (loading/empty/error/denied/disabled-by-plan) rendered; no CDN assets; money from minor units; Playwright journey for the main flow.
- [ ] `STATUS.md` updated; PR lists what is NOT done.
- [ ] Restore drill: backup restored to scratch, `validate.sh` checks + sample tenant isolation test pass; RPO/RTO measured and recorded.
- [ ] Load test meets targets set with the owner (record numbers); no cross-tenant leakage under concurrent load test.
- [ ] External penetration test report: no open critical/high findings (external item).
- [ ] Retention jobs delete only what the DECISIONS retention table allows; dry-run output attached.
- [ ] Runbooks exist for: payment webhook outage, tenant data exposure, restore, key rotation.
