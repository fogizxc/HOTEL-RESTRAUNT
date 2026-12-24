# Phase 02: Platform, subscription, entitlements

**Goal:** Super-admin console, plans, subscriptions, feature/usage entitlements, notifications, support.
**Depends on:** 1
**Schema:** `schema/02_platform_subscription.sql` (apply with `schema/validate.sh`; add new migrations, never edit this file after it ships)
**API tags:** Platform, Subscription, Notifications, Support (grep `x-phase: 2` in `openapi/openapi.yaml`)
**Screens:** `screens/phase-02.md` (rows with phase 2 in `SCREEN_MAP.csv`)

## Slices (one PR each, in order)
1. Platform tenants: create tenant with first owner invitation + default roles/series seed; suspend/reactivate (reads blocked, data kept).
2. Plans and versions (draft/publish/retire), plan entitlements, subscription state machine (trialing, active, past_due, grace, cancelled).
3. Entitlement service: effective features/limits = plan + overrides; hook into the request pipeline; usage counters; DISABLED_BY_PLAN responses.
4. Override flow with two-person approval (setter != approver) and expiry; audit.
5. Notifications (in-app + outbox email adapter interface), preferences; platform announcements.
6. Support tickets (tenant side + platform side), time-boxed support access grant (D-28).
7. Tenant onboarding checklist (M12), plan comparison/upgrade, payment methods/grace screens (UI only until phase 03 wires payment).
8. Platform dashboards (overview, health, revenue analytics) from read-only aggregates; security centre lists failed logins and webhook failures.

## Rules
- Suspended tenants: API returns 403 `tenant_suspended`, billing and data export still allowed for owner.
- No prices in code; trial/grace lengths come from plan data.
- Platform users never query tenant business tables (`hos_platform` has no grants there; test it).
- Plan downgrade never deletes data; over-limit blocks creation only.

## Done when (all must be true; paste evidence in the PR)
- [ ] `make verify` green (lint, typecheck, unit, integration, `schema/validate.sh`, OpenAPI validate, contract tests).
- [ ] Every new operation has: typed schema (no `x-contract-status: loose`), `x-permission`, authz test for each role from `rbac_matrix.csv` (allowed + denied), cross-tenant test (tenant B cannot read/modify tenant A's row -> 404).
- [ ] Every state-changing endpoint writes an audit event and is covered by an idempotency-replay test where the contract requires the header.
- [ ] Screens of this phase: all states (loading/empty/error/denied/disabled-by-plan) rendered; no CDN assets; money from minor units; Playwright journey for the main flow.
- [ ] `STATUS.md` updated; PR lists what is NOT done.
- [ ] Entitlement matrix test: every plan feature on/off changes the exact set of reachable operations.
- [ ] Override approval cannot be self-approved (DB check) and expires.
- [ ] Support access grant appears in tenant audit and notifies the owner.
