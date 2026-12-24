# Security pack

Read order for a security-relevant slice: `CONTROLS.md` (find the SEC-xx rows for your area) -> the area file. Everything else is reference.

| File | Purpose |
|---|---|
| THREAT_MODEL.md | assets, actors, trust boundaries, top threats and which control stops each |
| CONTROLS.md | numbered, verifiable controls SEC-01.. (each has a "how to verify") |
| TENANT_ISOLATION.md | how tenant/property isolation works and is tested |
| DATA_PROTECTION.md | personal data, India DPDP, ID documents, retention, card data |
| CLOUD_AND_SECRETS.md | environments, secrets, keys, network, backups |
| SECURITY_TESTS.md | test suites and CI gates |
| INCIDENT_RESPONSE.md | roles, severities, playbooks, notifications |
| SCHEMA_ADDITIONS.md | tables the screens need that the schema does not have yet |

Principles: deny by default; server decides; least privilege; defence in depth (app check + DB constraint); append-only history; no secrets or personal data in logs; synthetic data in non-prod.
