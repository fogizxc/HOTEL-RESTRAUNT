# SCAFFOLD (config files supplied with the repo)

All created but NOT yet exercised against application code (there is none). Phase 01 slice 1 must install pinned dependencies, make every item below pass, and record the output.

| File | Purpose | Strictness it enforces |
|---|---|---|
| `Makefile` | `make verify` = definition of green | single gate, real output in PRs |
| `package.json`, `.npmrc`, `.nvmrc` | workspaces, exact pins, no lifecycle scripts, Node 22, audit level high | supply chain |
| `tsconfig.base.json` | TS strict + noUncheckedIndexedAccess + exactOptionalPropertyTypes | type safety |
| `eslint.config.js` | no `any`, no floating promises, no console, no SQL string building, no `toFixed/parseFloat`, no web storage, no `pg` outside kernel, `react/no-danger` | security + money rules |
| `.dependency-cruiser.cjs` | no cycles; modules only via `index.ts`; web never imports api/db; kernel has no business logic | architecture |
| `scripts/check-dependency-age.mjs` | fails on any dependency published < 14 days ago (tested) | SEC-65 |
| `.gitleaks.toml`, `.github/dependabot.yml` | secret scan, update PRs with 14-day cooldown | SEC-60, SEC-65 |
| `infra/local/docker-compose.yml`, `Dockerfile`, `.dockerignore` | local stack; non-root slim runtime image with healthcheck | reproducibility |
| `.github/workflows/verify.yml` | CI: pack checks, schema+isolation on Postgres 16, `make verify` once a lockfile exists | merge gate |
| `.github/CODEOWNERS`, PR/issue templates | owner review, evidence checklist | process |
| `SECURITY.md`, `CONTRIBUTING.md` | disclosure + rules | process |

Slice 1 checklist: pin images/base image by digest; add devDependencies (exact, >14 days old); create `vitest`/`playwright` configs; make `eslint`, `arch`, `typecheck` pass on the first code; confirm `make verify` green in CI; turn on branch protection (require `verify`).
