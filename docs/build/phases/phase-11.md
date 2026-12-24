# Phase 11: HR & workforce (MONEY)

**Goal:** Employees, rosters, attendance, leave, payroll with maker-checker, payslips, performance, training.
**Depends on:** 1, 3, 9
**Schema:** `schema/11_hr_workforce.sql` (apply with `schema/validate.sh`; add new migrations, never edit this file after it ships)
**API tags:** HR, Payroll (grep `x-phase: 11` in `openapi/openapi.yaml`)
**Screens:** `screens/phase-11.md` (rows with phase 11 in `SCREEN_MAP.csv`)

## Slices (one PR each, in order)
1. Employees (encrypted bank/PAN fields), departments/designations, org chart, onboarding checklist.
2. Shift templates, roster with overlap prevention, swaps; attendance punches (device/mobile, idempotent) + regularisation.
3. Leave policies, balances, requests/approvals (balance >= 0), holiday calendar.
4. Salary structures, pay components, payroll run (calculate from structure + attendance + manual statutory lines), approve (not preparer), pay, payslips (immutable file), journal posting event.
5. Performance reviews, training records, offboarding/full-and-final, HR analytics, self-service and manager-approval mobile screens.
6. Recruitment: DEFER unless owner approves schema additions.

## Rules
- Employee PII and payroll are visible only to `hr.*` roles and the employee for own payslip; managers see only their team's attendance/leave.
- Payroll run states are forward-only; recalculation only in `draft/calculated`.
- No raw biometric templates; punches only (D-27).

## Done when (all must be true; paste evidence in the PR)
- [ ] `make verify` green (lint, typecheck, unit, integration, `schema/validate.sh`, OpenAPI validate, contract tests).
- [ ] Every new operation has: typed schema (no `x-contract-status: loose`), `x-permission`, authz test for each role from `rbac_matrix.csv` (allowed + denied), cross-tenant test (tenant B cannot read/modify tenant A's row -> 404).
- [ ] Every state-changing endpoint writes an audit event and is covered by an idempotency-replay test where the contract requires the header.
- [ ] Screens of this phase: all states (loading/empty/error/denied/disabled-by-plan) rendered; no CDN assets; money from minor units; Playwright journey for the main flow.
- [ ] `STATUS.md` updated; PR lists what is NOT done.
- [ ] Overlapping shifts rejected by DB; swap keeps no overlap.
- [ ] Payroll approve by preparer rejected (DB + API); approved run immutable; payslip file generated once.
- [ ] Payroll totals equal sum of lines; journal posted once on approval.
- [ ] Bank/PAN not returned by any list API; only masked last digits; decrypt requires `hr.payroll.view` + audit.
- [ ] Attendance punch replay (same idempotency key) records once.
