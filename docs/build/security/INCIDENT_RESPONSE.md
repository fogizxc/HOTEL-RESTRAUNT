# INCIDENT RESPONSE

## Roles
Incident commander (owner or delegate), engineering lead, communications lead, privacy/grievance officer, tenant liaison. Keep an on-call list in the ops runbook (external item).

## Severity
SEV1: cross-tenant exposure, payment compromise, credentials leaked, data loss, prod down > 30 min. SEV2: partial outage, webhook backlog, single-tenant data exposure. SEV3: degraded, no data risk.

## Steps
1. Detect/declare (alerts in ARCHITECTURE.md, tenant report, researcher). Open an incident record with timeline.
2. Contain: disable affected feature flag/tenant, revoke sessions/keys, block IPs, pause webhooks processing (keep receiving), take snapshot for forensics.
3. Assess: scope by tenant/data class using audit events + logs (hashed tenant ids); decide if personal data is involved.
4. Notify: affected tenants immediately (they are data fiduciaries); regulators/individuals per DPDP Rules and contract timelines (REVIEW exact windows with counsel; plan for early notification of the Data Protection Board and a detailed report afterwards).
5. Eradicate and recover: patch, rotate secrets, restore from backup if needed (verify with `validate.sh` + isolation test), monitor.
6. Post-incident: blameless review within 5 working days, add tests/controls, update THREAT_MODEL/CONTROLS, share summary with tenants.

## Playbooks (one page each in the ops runbook)
- Cross-tenant data exposure: freeze deploys, disable the route, identify rows via audit, notify, add regression test generated from the failing route.
- Razorpay secret/webhook compromise: rotate webhook secret with dual-secret window, rotate API key, reconcile all payments for the window against Razorpay, review refunds.
- Credential stuffing wave: tighten rate limits, force resets for affected users, check MFA bypass attempts.
- Insider/support abuse: revoke access, review audit and DB audit logs, notify tenant.
- Ransomware/data loss: isolate, restore PITR to clean point, replay deletion ledger, rotate everything.
- Provider outage (gateway/SMS): queue, communicate, switch tenants to cash/manual tenders, reconcile after.
