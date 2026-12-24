## Slice
Phase NN / slice K — <title>  (one vertical slice only)

## Checklist (all must be ticked; attach evidence)
- [ ] OpenAPI changed first; operations typed (no `x-contract-status: loose` left for this slice); `x-permission` set
- [ ] New migration file (no edits to shipped migrations); `schema/validate.sh` output pasted
- [ ] Tenant isolation: cross-tenant test added/updated; new tables pass `checks.sql`
- [ ] No tenant/property/role/price/tax/payment status taken from the client
- [ ] Idempotency + If-Match behaviour tested where the contract requires
- [ ] Audit event written for every state change; no PII/secrets in logs
- [ ] Money in integer minor units; no float arithmetic
- [ ] No UPDATE/DELETE on ledgers, finalized invoices, posted journals, audit
- [ ] UI states (loading/empty/error/denied/disabled-by-plan) + no CDN assets
- [ ] `docs/build/STATUS.md` updated

## `make verify` output (real, not summarised)
```
paste here
```

## NOT done / follow-ups
