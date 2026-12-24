# packages/kernel
No business logic. `db/` (only place allowed to import `pg`; tenant-bound `withTenantTx`), `money`, `ids`, `time` (business date), `errors` (problem+json), `pagination`, `idempotency`, `audit`, `redact`, `logger`, `crypto` (field encryption via KMS). 100% unit-tested; mutation-tested for money/tax.
