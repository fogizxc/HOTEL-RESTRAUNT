# ARCHITECTURE

## Shape
Modular monolith, one deployable API + one worker (same codebase) + one web app. Split later only if a module needs independent scaling (see scale path).

```
apps/api        Fastify, modules/<name>/{routes,service,repo,events}.ts
apps/worker     pg-boss consumers (outbox relay, notifications, reports, scans, reconciliation)
apps/web        React + Vite + Tailwind (built), TanStack Query, generated API client
packages/contracts   openapi types + zod/ajv validators GENERATED from docs/build/openapi/openapi.yaml
packages/kernel      money, ids, time/business-date, errors, pagination, idempotency, audit, tenant-context
db/migrations   copy of docs/build/schema/*.sql (psql runner); db/seed (synthetic only)
```

## Modules (map to phases; a module owns its tables)
iam+tenancy (1) · platform+subscription+notifications+support (2) · billing+payments+cash (3) · hotel (4) · restaurant-pos+qr (5) · kitchen (6) · housekeeping+maintenance (7) · inventory+procurement (8) · finance (9) · crm+loyalty+guest-portal (10) · hr (11) · reports+imports+integrations (12).

Boundary rules:
1. A module reads/writes only its own tables. Other modules are called through their exported service interface (`hotel.postFolioCharge()`), never by SQL on foreign tables. Exception: read-only reporting queries in `reports`.
2. Cross-module effects are events through the transactional outbox (`outbox_events`), consumed idempotently (e.g. `order.settled` -> inventory consumption, loyalty earn, journal posting).
3. Money movement is always: service call -> ledger append (folio/stock/journal/cash/loyalty) in the same DB transaction as the business change.
4. `packages/kernel` has no business logic. No circular imports (enforce with `dependency-cruiser` in `make lint`).

## Request pipeline (every authenticated request, in order)
1. Request id + structured log context. 2. Body size/type limits; raw body kept for webhooks. 3. Session lookup (cookie) or guest capability or API key; CSRF check on state changes. 4. Resolve membership -> tenant, scopes, permissions (cached per request only). 5. Entitlement check (feature enabled/limit). 6. Permission + scope check from the operation's `x-permission` (generated route table; unknown operation = 404). 7. Schema validation (ajv from OpenAPI), reject unknown fields. 8. Idempotency (if `x-idempotent`/header required): claim `(tenant, operation, key)`; replay stored response on same hash. 9. `BEGIN`; `set_config('app.tenant_id', ..., true)` and `app.property_ids`; run handler; version check (`If-Match`); append audit + outbox rows; `COMMIT`. 10. Store idempotent response; emit problem+json on error; log outcome without PII.
Handlers never open their own connection; they receive the tenant-bound transaction.

## Concurrency model
- Inventory/room allocation: insert into `room_allocations` (exclusion constraint) and `UPDATE room_type_inventory SET sold = sold + n` in one transaction; constraint violation -> 409 `inventory_unavailable`.
- Folio/ledger posting: unique `(source_domain, source_id, entry_type)` makes retries safe. Gapless invoice numbers: `app.next_invoice_number()` inside the finalising transaction.
- Version column + `If-Match` for edits; `SELECT ... FOR UPDATE` only for the documented triggers (refund ceiling, bill allocation).
- Retry policy: serialization/deadlock errors retried up to 3x with jitter inside the service, never the whole HTTP request twice.

## Real-time
KDS and floor boards: SSE `/kitchen/stream` fed by `LISTEN/NOTIFY` on outbox inserts; client reconnects with `Last-Event-ID` and refetches state (state is the source of truth, events are hints).

## Scale path (do in this order when metrics demand)
1. Vertical + read replica for reports (same `hos_app` role, same RLS). 2. PgBouncer in transaction mode (works because context is `set_config(..., true)`). 3. Partition `audit_events`, `folio_entries`, `inventory_ledger_entries`, `webhook_receipts` by month. 4. Move worker to its own deployment. 5. Extract `reports` to a warehouse fed by outbox events. 6. Shard by tenant only if a single DB is exhausted (tenant_id is already in every key).

## Observability
- Logs: JSON, fields `ts, level, request_id, tenant_hash, user_id, op, status, ms`; never bodies. Redaction list in `packages/kernel/redact.ts` with a unit test.
- Metrics (Prometheus/OTel): request rate/latency/error by `operationId`; DB pool saturation; outbox lag; webhook failures; payment intents stuck > 15 min; RLS-denied count; login failures; KDS ticket age.
- Traces: OpenTelemetry, trace id = request id.
- Alerts (page): webhook signature failures spike, outbox lag > 5 min, payment reconciliation mismatch > 0, 5xx > 2%, backup failure, disk > 80%, cross-tenant access test failure in canary.
- Health: `/health/live`, `/health/ready` (DB, storage, queue).

## Environments
| Env | Data | Gateway | Notes |
|---|---|---|---|
| local | synthetic seed | Razorpay test mode / mock | docker compose: postgres, minio, mailpit |
| ci | ephemeral DB per run | mock | runs `make verify` |
| staging | synthetic only | Razorpay test mode | same infra as prod, auto-deploy from `main` |
| prod | real | live mode | manual promote, migrations via approved job, no console DB access without break-glass |
Config only via env vars (`.env.example` lists names). One secret store per environment.
