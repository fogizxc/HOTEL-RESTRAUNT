# apps/worker
pg-boss consumers: outbox relay, jobs listed in `docs/build/BACKEND_LOGIC.md` section 4. Every job sets tenant context from the job's `tenant_id` and is idempotent.
