# CLAUDE.md — HospitalityOS build rules (read this file fully, nothing else yet)

Multi-tenant hotel + restaurant SaaS. Specs are done; you build, one phase at a time.

## Session start (always, in this order, and nothing more)
1. Read `docs/build/STATUS.md` (which phase/slice is current, last verify result).
2. Read the current phase file `docs/build/phases/phase-NN.md` and its screen digest `docs/build/screens/phase-NN.md`.
3. Open other files only when a slice needs them (DATABASE.md, BACKEND_LOGIC.md section for your module, BILLING.md, CONVENTIONS.md), by grep: `grep -n "operationId: <name>" docs/build/openapi/openapi.yaml`. Never read `openapi.yaml`, `frontend/stitch-export/**/*.html` or `handoff/**` in full.

## Order of authority (higher wins; record conflicts in DECISIONS.md)
CLAUDE.md > docs/build/DECISIONS.md > docs/build/security/ > docs/build/openapi/openapi.yaml > docs/build/schema/*.sql > docs/build/{CONVENTIONS,BILLING,RBAC,ARCHITECTURE,FRONTEND}.md > phase files > screen digests > `handoff/` specs (reference only) > design HTML (visual reference only).

## Working method
- One vertical slice per PR: migration → OpenAPI contract → service → tests → UI. Do not mix slices.
- Contract first: change `openapi.yaml` (typed schema, `x-permission`, error responses) before code. Operations marked `x-contract-status: loose` must be typed before you implement them.
- Schema changes go in a NEW migration file for the phase, never by editing a shipped file. New tenant tables must pass `docs/build/schema/checks.sql`.
- Run the verify command and paste its REAL output in the PR: `make verify` (lint, typecheck, unit, integration, `docs/build/schema/validate.sh`, OpenAPI validation, contract tests). Never write "tests pass" without output. If a command fails, say so and fix it.
- Update `docs/build/STATUS.md` at the end of every slice (what is done, what is NOT, next slice).

## Non-negotiable security rules
- Never trust `organizationId/tenant_id`, `propertyId`, role, permission, price, rate, tax, discount, totals or payment status coming from the browser or a guest token. Derive from session, database and server-side pricing.
- Tenant context is set per transaction (`set_config('app.tenant_id', $1, true)`), never per connection. Never bypass row-level security: no superuser/owner/BYPASSRLS connections at runtime, no `SECURITY DEFINER` shortcuts except the documented ledger triggers.
- Never UPDATE or DELETE finalized invoices, ledgers (folio, stock, journal, loyalty, cash movements), or audit events. Correct with reversing entries or credit notes.
- Money is integer minor units (paise) + currency. No floats anywhere in money paths.
- Every state-changing endpoint: permission check, tenant/property scope check, `Idempotency-Key` (where the contract says), `If-Match` version (where the contract says), audit event.
- Payment status changes only from verified gateway webhooks/API fetches. Verify signatures on the RAW body (BILLING.md). Card data is never stored or logged; gateway-hosted checkout only.
- No secrets, tokens, OTPs, passwords, ID numbers, phone/email or card data in logs, errors, analytics or test fixtures. Synthetic data only (`example.test` emails, 000-series phones).
- No new dependency without checking maintenance, licence and age (>14 days); pin exact versions.

## Boundaries
- Do not start a phase without the owner's written approval in STATUS.md. Parallel work is allowed only for phases approved together (`APPROVED PHASES 04,05`): one session per phase in its own git worktree/branch; never edit another phase's schema, phase or screen files; shared kernel changes only in the Core track. Do not push to `main`; open a PR from a branch.
- Do not invent features outside the specs/screens except production foundations (audit, security, backups). Put open questions in DECISIONS.md as REVIEW and ask the owner.
- Never edit `docs/build/schema/*.sql` that a previous phase shipped; add migrations. Never edit `handoff/` or the design HTML.
- Keep answers short. Report: what changed, verify output, what is NOT done.
