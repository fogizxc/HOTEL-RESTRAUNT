# HospitalityOS — multi-tenant hotel + restaurant SaaS

Status: **specification and design only; no application code yet.** The repository is prepared so Claude Opus can build the product phase by phase.

## Start here
- Owner: [`docs/build/README.md`](docs/build/README.md) — how to run the build with Opus, what you must decide, what only you can do.
- Agent: [`CLAUDE.md`](CLAUDE.md) — rules and reading order (agents read nothing else first).
- Progress: [`docs/build/STATUS.md`](docs/build/STATUS.md).

## What is here
| Path | Content |
|---|---|
| `CLAUDE.md`, `AGENTS.md` | agent rules |
| `docs/build/` | build pack: decisions, architecture, conventions, billing, RBAC, 12 phase files, PostgreSQL schema + tests, OpenAPI contract, screen map and digests, security pack |
| `frontend/stitch-export/` | the 233 original design screens (`code.html`, visual reference only) and `frontend/SCREEN-INVENTORY.csv` |
| `handoff/` | original product specifications (panels, engines, architecture, operations). Reference material; the build pack supersedes it where they differ (conflicts listed in `docs/build/DECISIONS.md`) |
| `Makefile`, `package.json`, `eslint.config.js`, `.dependency-cruiser.cjs`, `Dockerfile`, `infra/local/` | strict toolchain/config scaffold (`docs/build/SCAFFOLD.md`) |
| `apps/`, `packages/`, `db/`, `tests/` | empty workspaces with README rules; Opus fills them |
| `docs/legal/` | DRAFT privacy/terms/DPA templates for your lawyer |
| `.env.example` | environment variable names (no values) |

## Verify the pack
```bash
SUPERUSER_URL=postgresql://postgres:***@localhost:5432/postgres docs/build/schema/validate.sh   # schema + isolation tests
python3 docs/build/tools/check_pack.py                                                          # cross-file consistency
python -m openapi_spec_validator docs/build/openapi/openapi.yaml                                # contract
```
Recorded output: `docs/build/schema/LAST_RUN.txt`.

## Not production-ready
Nothing is implemented. Before launch: build and test all phases, resolve REVIEW decisions (tax, retention, hosting), merchant account, legal review, penetration test, pilot. See `docs/build/DECISIONS.md` and `docs/build/security/`.
