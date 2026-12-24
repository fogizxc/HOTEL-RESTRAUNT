# THREAT MODEL (STRIDE-lite, per boundary)

Assets: tenant business data, guest/employee personal data, ID documents, payment records/gateway secrets, ledgers/invoices, credentials/sessions, availability inventory, audit trail.
Actors: anonymous internet, guest (OTP/QR), staff (various roles), tenant admin, platform admin, integrations/webhook senders, malicious tenant, insider with DB/cloud access.
Boundaries: browser<->API, public/guest endpoints, webhook endpoint, API<->DB (tenant context), API<->object storage, worker<->providers, CI/CD<->cloud, backups.

| # | Threat | Where | Stopped by |
|---|---|---|---|
| T1 | Cross-tenant read/write (IDOR, SQL bug, missing filter) | every query | RLS forced + composite FKs + 404 policy + isolation tests (SEC-20..25) |
| T2 | Privilege escalation via client-sent role/permission/property | API | server-resolved permissions, schema rejects unknown fields (SEC-14, SEC-17) |
| T3 | Credential stuffing, brute force, MFA bypass | login/OTP | argon2id, lockout, rate limits, TOTP, step-up (SEC-01..08) |
| T4 | Session theft/CSRF/fixation | web | `__Host-` HttpOnly cookie, CSRF header, rotation, CSP (SEC-09..12) |
| T5 | Price/total/discount tampering | orders, bookings | server pricing, snapshots, DB sum CHECKs (SEC-30, SEC-31) |
| T6 | Fake payment confirmation (forged callback/webhook) | checkout, webhook | raw-body HMAC, event dedupe, amount match, gateway fetch (SEC-32..36) |
| T7 | Double charge / double refund / double posting | payments, folio | idempotency keys, unique source indexes, refund ceiling trigger (SEC-37..40) |
| T8 | Double booking / overbooking race | reservations | exclusion constraint + inventory CHECK + tests (SEC-41, SEC-42) |
| T9 | Negative or phantom stock | inventory | ledger + trigger + CHECK (SEC-43) |
| T10 | Tampering with finance/audit history by insider or bug | ledgers | append-only triggers, no UPDATE/DELETE grants, immutable invoices/journals (SEC-26..29) |
| T11 | QR abuse (guessable/replayed/stolen QR, room-charge fraud) | QR | hashed random tokens, rotation, capability scope, guest verification for room charge (SEC-44..47) |
| T12 | Malicious upload (malware, polyglot, path traversal, huge file) | files | allow-list, byte sniffing, size cap, scan, random keys, signed URLs (SEC-48..51) |
| T13 | Personal-data leakage via logs, exports, errors, analytics | everywhere | redaction, export approval, problem+json hygiene (SEC-52..56) |
| T14 | Secret leakage (repo, CI, logs) | build/run | secret manager, scanning, rotation (SEC-60..64) |
| T15 | Supply-chain compromise | deps/CI | pinning, age rule, audit, SBOM (SEC-65..67) |
| T16 | Platform-admin / support abuse | platform | no impersonation, time-boxed read-only grants, audit (SEC-18, SEC-19) |
| T17 | DoS / cost abuse on public endpoints | public | rate limits, body caps, pagination caps, WAF (SEC-57..59) |
| T18 | Data loss / ransomware | infra | PITR, immutable backups, restore drills (SEC-68..70) |
| T19 | SSRF / injection / XSS | API/UI | parameterised SQL only, no server fetch of user URLs, output escaping, CSP (SEC-13, SEC-15, SEC-16) |
| T20 | Webhook endpoint abuse (flooding with valid-looking events) | webhook | cheap verify-first path, receipts table, alerting (SEC-36) |
