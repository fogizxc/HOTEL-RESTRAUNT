# SECURITY TESTS (what must exist, where it runs)

| Suite | Content | Runs |
|---|---|---|
| Schema | `schema/validate.sh`: apply 00..12, `checks.sql`, `isolation_test.sql` | every PR (CI) |
| Tenant IDOR generator | for every operation with a path id: create entity as tenant A, call as tenant B (all roles) -> 404; list endpoints never return A rows | every PR |
| Authz matrix | generated from `rbac_matrix.csv` x operations: role without permission -> 403; with permission -> not 403; property-scoped user outside scope -> 404/403 | every PR |
| Forbidden-fields | for every typed request: inject `tenant_id`, `property_id`, `role`, `price*`, `total*`, `status`, `payment_status` -> 422 | every PR |
| Idempotency | every op with `Idempotency-Key`: replay same body (same response), different body (422), concurrent duplicates (one effect) | every PR |
| Concurrency | 50-parallel: last-room booking, same table, invoice numbers, refund ceiling, stock issue, loyalty redeem, cash shift open | nightly + before phase sign-off |
| Payments | webhook suite (BILLING.md s10), checkout tamper, amount mismatch, replay, out-of-order | every PR touching billing |
| Auth | lockout, MFA required, recovery single-use, step-up, session expiry/rotation, CSRF, password reset token reuse | every PR touching iam |
| Files | disallowed type, polyglot, oversize, path traversal name, EICAR, quarantined download | every PR touching files |
| Logging | plant PII/secret canaries in requests; assert absent from logs/audit/errors | every PR |
| QR/guest | token rotation/revocation, cross-table access, price tamper, room-charge without verification, rate limits | every PR touching QR |
| Static | lint rules (no raw SQL fragments, no `dangerouslySetInnerHTML`), TypeScript strict, secret scan (gitleaks), dependency audit (OSV, fail high), licence check | every PR |
| Dynamic | OWASP ZAP baseline against staging | nightly |
| Resilience | restore drill, failover test, webhook outage replay | quarterly |
| Pen test | external, before first paying customer; retest after fixes | pre-launch (external item) |

Rules: a bug fix adds a failing test first; security tests are never skipped to make CI green; flaky security tests are fixed, not retried.
