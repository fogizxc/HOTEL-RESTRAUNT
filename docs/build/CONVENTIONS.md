# CONVENTIONS

## API
- Base `/v1`. JSON, UTF-8. camelCase is NOT used: fields are `snake_case` (matches DB and OpenAPI).
- Success: `{ "data": <entity> }` or `{ "data": [..], "page": { "next_cursor": "..", "has_more": true } }`. Creates return 201 + entity. No-body actions return 204.
- Errors: RFC 9457 `application/problem+json`: `{type,title,status,code,detail,request_id,errors:[{field,code,message}]}`. Never include SQL, stack traces, other tenants' data. Tenant-foreign ids return 404 (not 403).
- Error codes (stable): `validation_failed, unauthenticated, forbidden, not_found, version_conflict(412), precondition_required(428), idempotency_key_reuse(422), idempotency_in_progress(409), inventory_unavailable(409), state_conflict(409), rate_limited(429), entitlement_denied(403), step_up_required(403), payment_mismatch(409), period_closed(409), insufficient_stock(409), refund_exceeds_balance(409)`. DB errors map: 23505->`state_conflict`/duplicate, 23P01->`inventory_unavailable`, 23514->domain code by constraint name, 42501->`forbidden`.
- Pagination: cursor (opaque, keyset on `(sort_key,id)`), `limit` 1-100 default 25. No offset pagination on ledgers.
- Filtering: explicit documented query params only; no raw SQL-ish `filter=` strings.
- Unknown request fields are rejected (`additionalProperties: false`) on typed schemas.

## Money
- `*_minor` = integer paise (BIGINT / JS `bigint`-safe via string in JSON if > 2^53; v1 amounts fit in number). Currency `INR`. Never floats, never `toFixed` for logic. Quantity of stock uses NUMERIC(14,4) as string in JSON.
- Display only at the edge: `Intl.NumberFormat('en-IN', {style:'currency', currency})` on `minor/100`.
- Percentages/rates are basis points (`rate_bps`: 500 = 5%). Rounding: half-up to paise per line; remainders of splits go to the first part.
- All totals are computed server-side; request bodies carry quantities and ids, never prices/totals/tax.

## Idempotency (header `Idempotency-Key`, 8-128 chars)
1. Required on every operation whose OpenAPI lists the parameter. 2. Store `(tenant_id, operation, key, sha256(canonical body), status)` in `idempotency_records` BEFORE work. 3. Same key + same hash + completed -> return stored status/body (header `Idempotent-Replay: true`). 4. Same key + different hash -> 422 `idempotency_key_reuse`. 5. In progress -> 409 `idempotency_in_progress` with `Retry-After`. 6. TTL 48 h. 7. Webhooks dedupe on provider event id (`webhook_receipts`), jobs on `idempotency_key` columns. 8. Clients generate a UUID per user intent and reuse it on retry (double-tap safe); UI disables the button while in flight.
Auth endpoints (`login`, `verifyMfa`, ...) are naturally idempotent or rate-limited instead.

## Optimistic concurrency
Every editable entity has `version` (bumped by trigger). Responses carry `ETag: "<version>"`; edits and state-transition actions require `If-Match: "<version>"`. Missing -> 428; stale -> 412 `version_conflict` with the current entity so the UI can offer reload/merge. Version is never trusted for anything but this check.

## Time
- Store UTC `timestamptz`. Stay nights and business dates are `date` in the property's timezone. `business_date = date(now() at property tz - cutoff)`; cutoff default 04:00. Night audit advances it.
- API timestamps ISO-8601 with offset; dates `YYYY-MM-DD`. UI shows property time (IST default) with explicit label where a user is in a different zone.
- Ranges are half-open: stay `[arrival, departure)`; checkout day does not block the next arrival.

## Files
- Upload = `POST /files/uploads` -> signed PUT URL -> `POST /files/{id}/complete`. Allow-list: pdf, jpeg, png, webp, csv, xlsx; max 20 MB; server re-detects type from bytes; sha256 verified; stored under `tenant/<hash>/<uuid>` (no user-controlled path); `scan_status=pending` until malware scan, never served while pending/quarantined; downloads via 5-minute signed URLs; ID documents classification `id_document` are audited on every download and have `delete_after`.
- Images served never inline-execute (`Content-Disposition`, `X-Content-Type-Options: nosniff`).

## Naming and style
- Tables plural snake_case; every tenant table `tenant_id` first column, PK `(tenant_id, id)`, composite FKs. Enums are CHECK constraints (text), not PG enums.
- Operation ids camelCase verbs (`createReservation`); permission keys `domain.resource.action`.
- Dates in tests are fixed; no `now()` in assertions without freezing time.
- Every migration is forward-only, has a comment header, and keeps `docs/build/schema/checks.sql` green.

## Rate limits (per IP + per principal; 429 + `Retry-After`)
Login 10/min/IP, 5 failures lock (D-14); OTP send 3/hour/destination; public availability 60/min/IP; QR resolve 30/min/IP; webhooks unlimited but cheap (verify, store, ack < 5 s).
