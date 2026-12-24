# READINESS: what Opus gets, and what is still open

| Need | Where | State |
|---|---|---|
| Rules and reading order | `CLAUDE.md`, `AGENTS.md`, PR template, CODEOWNERS | Ready |
| Product scope, 233 screens -> phases/routes/permissions | `SCREEN_MAP.csv`, `screens/`, `phases/` | Ready (mapping is a proposal, verify per slice) |
| System design (modules, pipeline, scale, observability, envs) | `ARCHITECTURE.md` | Ready |
| Database design | `schema/*.sql` (170 tables, tested), `DATABASE.md` (generated catalogue + ERD) | Ready; 18 additions listed in `security/SCHEMA_ADDITIONS.md` |
| Backend logic (state machines, algorithms, events, jobs, posting rules) | `BACKEND_LOGIC.md`, `BILLING.md` | Ready as rules; code is Opus's job |
| API contract | `openapi/openapi.yaml` (466 ops) | 249 typed, 217 loose (must be typed in-slice) |
| Auth/RBAC | `RBAC.md`, `rbac_matrix.csv`, `seed_permissions.sql` | Ready |
| Money rules (tax, invoices, Razorpay, refunds, cash) | `BILLING.md` | Ready; tax rates are data and REVIEW with CA |
| Security | `security/*` (70 numbered controls, threat model, tests, IR) | Ready |
| Frontend rules | `FRONTEND.md` + screen digests | Ready |
| Automated enforcement | `.github/workflows/verify.yml` (OpenAPI, consistency, schema+isolation, secret patterns) | Ready; app-level `make verify` is created in phase 01 slice 1 |
| Owner decisions | `DECISIONS.md` | REVIEW rows open (see list there) |

Not present by design (Opus creates, phase 01 slice 1): application scaffold, `Makefile`, lint/dependency-cruiser config, docker compose, generated API client, CI job for `make verify`.
After you merge: enable branch protection on `main` (require PR, require `verify`, require CODEOWNERS review, block force-push).
