# TENANT ISOLATION

## Model
Tenant (organisation) -> legal entities -> properties -> outlets. Every business row carries `tenant_id` (first column of PK) and, where relevant, `property_id`/`outlet_id`.
Layers: (1) session -> membership -> tenant and scopes; (2) service checks scope; (3) PostgreSQL RLS policy `tenant_isolation` on every tenant table, **FORCED**, for role `hos_app`; (4) composite foreign keys so a child can never point at another tenant's parent; (5) tests.

## Context protocol (the one way to talk to the DB)
```
BEGIN;
SELECT set_config('app.tenant_id', $tenant, true);          -- transaction-local
SELECT set_config('app.property_ids', $csv_or_empty, true); -- empty = whole tenant
-- handler SQL --
COMMIT;
```
- Pool connections are shared; context never leaks because it is transaction-local. Works with PgBouncer transaction mode.
- No context => `tenant_id = NULL` => zero rows, inserts denied. The API refuses to open a handler transaction without a validated tenant.
- Workers set the same context from the job's `tenant_id` (jobs carry it; never read it from payload fields that a client could influence without verification).

## Global (non-tenant) tables, explicit allow-list
`tenants` (RLS by id), `users`, `user_tenants`, `sessions`, `mfa_methods`, `mfa_recovery_codes`, `permissions`, `plans`, `plan_entitlements`, `announcements`, `public_property_directory`, `provider_account_directory`, `webhook_receipts`. They hold no business data. Adding a table to this list needs an owner decision recorded in DECISIONS.md and an update of `checks.sql`.

## Roles
`hos_owner` migrations only. `hos_app` runtime (RLS applies, no BYPASSRLS, cannot DDL). `hos_platform` platform console: only `tenants`, `users`, `user_tenants`, plans and announcements. Superuser is never used by the app.
Stock balances and loyalty balances are written only by `SECURITY DEFINER` triggers (owner has an explicit RLS policy for these two tables; nothing else uses SECURITY DEFINER).

## Rules for new code
1. New tenant table: `tenant_id` first in PK, composite FKs, `SELECT app.protect('table'[, 'property_col'[, append_only]])`, `app.versioned()` if editable. `checks.sql` must stay green.
2. Foreign IDs from clients are always looked up inside the tenant transaction; not found => 404.
3. Reports/exports use the same role and context.
4. Unique constraints are `(tenant_id, ...)`, never global (except documented globals like invoice numbers per legal entity).
5. Caches (in-memory, CDN, query cache) key by tenant; no shared cache of authorised data. Search indexes carry `tenant_id` filters enforced server-side.
6. File storage keys carry a tenant hash prefix; downloads check the `file_objects` row via RLS first.
7. Webhooks/public endpoints resolve the tenant only through the global directories (`provider_account_directory`, `public_property_directory`, QR token hash), never from user-supplied ids.
8. Backups/restore operate on whole clusters; per-tenant export is done through the application (with RLS), not `pg_dump` filters.

## Verification
`schema/isolation_test.sql` (about 70 assertions): no-context, cross-tenant read/insert/update, composite-FK escapes, property scope, platform role grants, DDL denial, append-only, and invariants. CI runs it on every PR plus the generated 404 test over every `{id}` operation (SECURITY_TESTS.md).
