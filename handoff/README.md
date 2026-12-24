# handoff/ — original product specifications (reference only)

These documents describe the intended product (12 workspaces, shared engines, architecture, operations, security, tests). They are **not** the build instructions. Agents build from `CLAUDE.md` and `docs/build/`, which supersede this folder where they differ (see `docs/build/DECISIONS.md`, section "Spec conflicts").

Contents: `panels/` (12 workspace specs) · `engines/` (subscription, QR, order/KOT/billing, payments/folio, inventory/recipes, CRM) · `docs/` (scope, architecture, tenancy, domain events, database model, API contracts, cross-panel workflows, supporting screens) · `operations/` (migration, deployment, integrations, observability) · `security/SECURITY-THREAT-MODEL.md` · `testing/` (test plan, acceptance matrix) · `decisions/OPEN-DECISIONS-REGISTER.md` (now answered in `docs/build/DECISIONS.md`).
Design screens: `frontend/stitch-export/`. Screen mapping: `docs/build/SCREEN_MAP.csv`.
Open a file here only when a slice needs wording that the build pack lacks; do not read the folder in bulk.
