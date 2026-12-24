# CONTROLS (each is verifiable; "V:" = how)

## Identity and sessions
- SEC-01 Passwords hashed with argon2id (memory >= 64 MiB, t>=3), min length 12, breached-password check. V: unit test on params; reject "Password123".
- SEC-02 Login errors are generic; timing equalised for unknown users. V: test compares messages/status.
- SEC-03 5 failed logins lock the user 15 min; unlock by reset. V: integration test.
- SEC-04 TOTP (RFC 6238, 30 s, +-1 step), secret encrypted at rest; recovery codes hashed, single-use. V: tests.
- SEC-05 MFA required for every staff session before tenant selection. V: calls with half-authenticated session -> 401 `mfa_required`.
- SEC-06 Step-up (<=10 min) for operations flagged `x-step-up`. V: contract test enumerates flagged ops, each returns 403 `step_up_required` without it.
- SEC-07 Guest OTP: 6 digits, hashed, 10 min, 5 attempts, 3 sends/h/destination, single use. V: tests.
- SEC-08 Password reset/invitation tokens: random >=128 bit, hashed, single use, expire (30 min / 7 days). V: tests.
- SEC-09 Session cookie `__Host-`, HttpOnly, Secure, SameSite=Lax; server-side revoke on logout/password change/MFA reset/user suspend. V: tests.
- SEC-10 Idle 30 min / absolute 12 h; new session id after login, MFA, tenant select. V: tests.
- SEC-11 CSRF header required on state-changing cookie-authenticated calls. V: test without header -> 403.
- SEC-12 CSP, HSTS, `X-Content-Type-Options`, `Referrer-Policy`, frame-ancestors none (except none), no inline script. V: header test + scanner.

## Authorisation
- SEC-13 Deny by default: every route in the generated table has `x-permission`; unmapped routes 404. V: startup assertion + test.
- SEC-14 Permissions resolved server-side from DB per request; client-sent role/tenant/property ignored. V: tests send forged values.
- SEC-15 All SQL parameterised; ORM/query-builder raw fragments banned by lint. V: lint rule + grep gate.
- SEC-16 Output encoding; no `dangerouslySetInnerHTML` on user data. V: lint + e2e XSS payload test.
- SEC-17 Request schemas `additionalProperties:false`; price/total/status/tenant fields rejected. V: tests post forbidden fields -> 422.
- SEC-18 Platform admins have no grants on tenant business tables. V: `isolation_test.sql` case + grants query.
- SEC-19 Support access = time-boxed, read-only, tenant-visible, audited. V: test expiry and audit row.

## Tenant isolation
- SEC-20 Every tenant table has `tenant_id`, forced RLS, policy. V: `schema/checks.sql` in CI.
- SEC-21 Runtime role is not owner/superuser/BYPASSRLS, cannot create objects. V: checks.sql.
- SEC-22 Tenant context set per transaction via `set_config(...,true)`; none -> zero rows. V: isolation test.
- SEC-23 Composite FKs include tenant_id. V: checks.sql.
- SEC-24 Property/outlet scope enforced in RLS and service. V: isolation test + authz tests.
- SEC-25 Cross-tenant ids return 404; generated test over every `{id}` route. V: CI.

## Integrity and audit
- SEC-26 Ledgers append-only (trigger + no UPDATE/DELETE/TRUNCATE grant): audit, folio, stock, cash movements, payment allocations, loyalty, consent, depreciation, payslips. V: checks.sql + isolation test.
- SEC-27 Finalized invoices and posted journals immutable (triggers). V: isolation test.
- SEC-28 Audit event for every state change with actor, scope, reason, safe before/after (no PII). V: contract test: each mutating op emits `x-audit`.
- SEC-29 Audit viewer read-only; audit export requires `audit.events.view` + step-up. V: tests.

## Business-rule integrity
- SEC-30 Server-side pricing and tax; snapshots on reservation_rooms/order_items. V: tests.
- SEC-31 DB CHECK on totals (invoices, bills). V: isolation test.
- SEC-32 Webhook HMAC-SHA256 on raw bytes, constant-time compare, before parsing. V: webhook suite.
- SEC-33 Checkout callback signature verified; status only from gateway fetch/webhook. V: tests.
- SEC-34 Amount/currency/order must equal the intent. V: mismatch test.
- SEC-35 Event dedupe on provider event id; out-of-order tolerated. V: tests.
- SEC-36 Webhook failures alert; verify-first cheap path; response < 5 s. V: load test + alert test.
- SEC-37 Idempotency on all money/order/booking/stock POSTs. V: replay tests per op.
- SEC-38 Unique source indexes prevent double posting (folio, journal, payment allocation). V: isolation test.
- SEC-39 Refund ceiling by DB trigger + service; requester != approver. V: parallel refund test.
- SEC-40 Gapless invoice numbering under concurrency. V: 50-parallel test.
- SEC-41 No double-booking: exclusion constraints (rooms, tables, shifts, periods). V: isolation test.
- SEC-42 No overbooking unless explicit limit. V: isolation test + 50-parallel booking test.
- SEC-43 No negative stock/loyalty/leave balances (CHECK). V: tests.

## QR and guest access
- SEC-44 QR tokens random >=128 bit, only SHA-256 stored, rotate/revoke. V: tests.
- SEC-45 QR session is a capability scoped to destination, short TTL. V: IDOR tests.
- SEC-46 Room charge needs verified guest + in-house stay. V: tests.
- SEC-47 Public endpoints rate-limited and return no PII. V: tests + response schema review.

## Files
- SEC-48 Type allow-list + byte sniffing + 20 MB cap. V: upload tests.
- SEC-49 Random storage keys, no user path segments. V: unit test.
- SEC-50 Malware scan before availability; quarantine. V: EICAR test.
- SEC-51 Signed URLs <= 5 min; ID document downloads audited. V: tests.

## Data protection and logging
- SEC-52 Structured logs with redaction; no bodies. V: test greps logs for planted PII/secrets.
- SEC-53 Field-level encryption for ID numbers, bank accounts, PAN, TOTP secrets (envelope keys in KMS). V: DB dump shows ciphertext.
- SEC-54 TLS 1.2+ everywhere; DB and storage encrypted at rest. V: infra check.
- SEC-55 Exports need justification; large PII exports need approval; expire. V: tests.
- SEC-56 Retention jobs enforce DECISIONS retention table. V: dry-run report.

## Abuse resistance
- SEC-57 Body size limits, pagination caps, query timeouts (5 s default), statement_timeout on runtime role. V: tests.
- SEC-58 Rate limits per IP/principal (CONVENTIONS). V: tests.
- SEC-59 WAF/edge protection in front of public endpoints. V: infra check (external).

## Secrets and supply chain
- SEC-60 No secrets in repo/images; `.env.example` names only; secret scanning in CI + pre-commit. V: gitleaks run.
- SEC-61 Per-environment secret store; rotation procedures; tenant gateway secrets by reference. V: runbook drill.
- SEC-62 Least-privilege IAM; no shared admin keys; break-glass logged. V: review.
- SEC-63 Production DB not reachable from the internet. V: network scan.
- SEC-64 Test-mode gateway keys rejected in production. V: boot test.
- SEC-65 Exact dependency pins, lockfile, 14-day age rule, `npm audit`/OSV in CI (fail on high). V: CI.
- SEC-66 CI uses ephemeral credentials (OIDC), protected branches, required reviews, signed images. V: settings review.
- SEC-67 SBOM generated per build. V: artifact exists.

## Resilience
- SEC-68 PITR + daily snapshots + immutable offsite copy. V: restore drill.
- SEC-69 Restore drill each quarter with isolation test on the restored DB. V: drill record.
- SEC-70 Runbooks tested (webhook outage, exposure, key rotation). V: game day.
