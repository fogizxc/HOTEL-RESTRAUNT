# Phase 01: Foundation

**Goal:** Tenancy, identity, roles, audit, files, outbox: everything later phases stand on.
**Depends on:** none
**Schema:** `schema/01_foundation.sql (+ 00_bootstrap_roles.sql, seed_permissions.sql)` (apply with `schema/validate.sh`; add new migrations, never edit this file after it ships)
**API tags:** Auth, Guest Auth, Tenancy, Access, Audit, Files, System (grep `x-phase: 1` in `openapi/openapi.yaml`)
**Screens:** `screens/phase-01.md` (rows with phase 1 in `SCREEN_MAP.csv`)

## Slices (one PR each, in order)
1. Repo scaffold: monorepo layout (ARCHITECTURE.md), `Makefile` with `verify`, docker compose (postgres 16, minio, mailpit), CI running `make verify`, SQL migration runner (psql as `hos_owner`), `.env` loading from `.env.example` names, `/health/live|ready`.
2. DB roles + tenant-context middleware (`set_config(...,true)` per transaction) + wire `schema/isolation_test.sql` and `checks.sql` into CI.
3. Auth: argon2id passwords, server sessions, `__Host-` cookie, CSRF, lockout (D-14), forgot/reset/change password, invitations, generic error messages.
4. MFA: TOTP enrol/confirm/verify, recovery codes (hashed), step-up, MFA required (D-13). Secrets encrypted with app key from the secret store.
5. RBAC: permission seed, role CRUD, scoped assignments, effective-permission resolver, route guard generated from `x-permission`, entitlement hook (stub until phase 02).
6. Org structure: legal entities, properties (+ public slug directory), outlets, departments; property switcher semantics (`X-Property-Id` validated).
7. Audit writer (in-transaction) + audit viewer; request id propagation; redaction library with tests.
8. Idempotency middleware, optimistic concurrency (ETag/If-Match), problem+json mapper, cursor pagination helper.
9. Files: upload slots, completion, malware-scan job (ClamAV container or provider), signed downloads, classification + audit on `id_document` downloads.
10. Outbox table writer + pg-boss worker + relay; notification stub; guest OTP (request/verify) with hashed codes and rate limits.
11. Frontend shell: tokens, layout, router from SCREEN_MAP, auth/MFA/invitation/forgot screens, property switcher, 403/404/500, shared state components, account security page (M09).

## Rules
- Every table in this phase passes `checks.sql`; new tables follow the same pattern (`app.protect`).
- Super-admin impersonation does not exist; no endpoint returns data across tenants.
- Passwords never logged; reset tokens single-use, 30 min, hashed; invitation tokens hashed.
- Session fixation prevented (new session id on login/MFA/tenant select); logout revokes server-side.
- Platform admins authenticate against the same users table with `is_platform_admin`; they cannot select a tenant they are not granted support access to.

## Done when (all must be true; paste evidence in the PR)
- [ ] `make verify` green (lint, typecheck, unit, integration, `schema/validate.sh`, OpenAPI validate, contract tests).
- [ ] Every new operation has: typed schema (no `x-contract-status: loose`), `x-permission`, authz test for each role from `rbac_matrix.csv` (allowed + denied), cross-tenant test (tenant B cannot read/modify tenant A's row -> 404).
- [ ] Every state-changing endpoint writes an audit event and is covered by an idempotency-replay test where the contract requires the header.
- [ ] Screens of this phase: all states (loading/empty/error/denied/disabled-by-plan) rendered; no CDN assets; money from minor units; Playwright journey for the main flow.
- [ ] `STATUS.md` updated; PR lists what is NOT done.
- [ ] Isolation test passes in CI and fails if RLS is disabled on any table (prove by temporarily disabling one in a scratch DB).
- [ ] Login lockout, MFA required, recovery code single-use, step-up window, session expiry, CSRF rejection each have tests.
- [ ] A user of tenant A with every permission still gets 404 for tenant B ids on all Phase 1 operations (generated test over the route table).
- [ ] Upload of disallowed type/oversize/mismatched bytes is rejected; quarantined file is never downloadable.
- [ ] Logs scanned in test: no password, token, OTP, email or phone appears for a login/reset/OTP flow.
