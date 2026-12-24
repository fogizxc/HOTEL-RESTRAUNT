# CLOUD AND SECRETS

Vendor-neutral; names below are roles, map them to the chosen provider (D-12 REVIEW; preferred India region).

## Topology
Edge (CDN/WAF/TLS) -> load balancer -> API containers + worker containers (private subnets) -> managed PostgreSQL 16 (private, Multi-AZ, PITR) + object storage (private buckets, SSE-KMS) + secret manager + KMS. No public DB/object endpoints. Egress allow-list for workers (Razorpay, messaging providers, scanner).

## Environments and accounts
Separate cloud accounts/projects for prod and non-prod. Staging uses Razorpay test mode and synthetic data. Break-glass prod access: named, time-limited, MFA, logged, reviewed.

## Secrets
- Stored only in the secret manager; injected as env vars at deploy; never in git, images, CI logs, Terraform state in plaintext, or chat.
- `.env.example` lists names only. App refuses to boot in production if a required secret is missing or looks like a test/default value.
- Inventory: `DATABASE_URL_APP`, `DATABASE_URL_OWNER` (migration job only), `SESSION_SECRET`, `FIELD_ENCRYPTION_KEY_ID` (KMS key reference), `RAZORPAY_*`, `SMTP_*`/provider keys, `STORAGE_*`, `MALWARE_SCAN_*`, `OTEL_*`.
- Tenant-specific gateway secrets: secret manager path in `payment_provider_accounts.secret_ref`; app role may read only `tenants/*/razorpay/*`.
- Rotation: DB passwords 90 days, API/webhook secrets on staff change or suspicion (dual-secret window for webhooks), KMS keys annual with re-wrap; every rotation has a runbook step and a test in staging.

## Keys and encryption
KMS envelope encryption for field-level data (ID numbers, bank/PAN, TOTP secrets): data key per tenant, wrapped by KMS; key id stored with ciphertext; decrypt calls audited. Disk/DB/object encryption at rest enabled. TLS 1.2+ only; HSTS; internal traffic TLS where supported.

## Database access
Roles: `hos_owner` (migration job only, short-lived credentials), `hos_app`, `hos_platform`, read-only analyst role (RLS applies, no BYPASSRLS) for support queries under audit. `statement_timeout=5s`, `idle_in_transaction_session_timeout=15s` on `hos_app`.

## CI/CD
Protected `main`; required reviews + `make verify`; OIDC to cloud (no long-lived keys); image build from lockfile, scanned, signed, SBOM; migrations run by a gated job as `hos_owner` with `validate.sh` result attached; deploy with health checks and automatic rollback; infra as code reviewed like app code.

## Backups and DR
PITR 14 days, daily snapshots 35 days, copy to a second region/account with write-once retention. Quarterly restore drill measuring RPO/RTO (targets D-table REVIEW: RPO 15 min, RTO 4 h). Object storage versioning on; deletes soft for 30 days.

## Monitoring
Cloud audit logs on; alerts for IAM changes, public bucket policy changes, WAF block spikes, KMS decrypt anomalies, secret reads outside deploy windows.
