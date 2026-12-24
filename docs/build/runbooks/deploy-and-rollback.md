# Deploy and rollback
Deploy: merge PR (CI green) -> build image from lockfile -> staging auto-deploy -> run migration job (`hos_owner`, `validate.sh` result attached) -> smoke test (login+MFA, create order, test payment) -> owner promotes to prod -> migration job -> rolling deploy with health checks.
Migrations are forward-only and backward-compatible for one release (expand, deploy, contract later). Never drop/rename a column in the same release that stops using it.
Rollback: redeploy previous image (migrations stay; they are compatible). If a migration was destructive/wrong: restore per `restore-from-backup.md`, never hand-edit ledgers. After rollback: freeze deploys, write incident note, add a test.
Feature flags (plan entitlements) disable a feature without redeploy.
