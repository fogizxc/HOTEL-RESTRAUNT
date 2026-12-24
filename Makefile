# `make verify` is THE definition of green (CLAUDE.md). Every target must work from a clean clone.
SHELL := /bin/bash
.SHELLFLAGS := -eu -o pipefail -c
SUPERUSER_URL ?= postgresql://postgres:postgres@localhost:5432/postgres

.PHONY: help install up down db-reset db-validate openapi-validate pack-check lint format arch typecheck test test-int e2e deps-age secrets contracts verify

help: ## list targets
	@grep -E '^[a-z-]+:.*##' $(MAKEFILE_LIST) | sed 's/:.*##/ -/'

install: ## exact install (no lifecycle scripts)
	npm ci

up: ## local postgres, object storage, mail catcher, malware scanner
	docker compose -f infra/local/docker-compose.yml up -d --wait
down:
	docker compose -f infra/local/docker-compose.yml down

db-reset: ## recreate the local dev database from docs/build/schema (psql, hos_owner)
	SUPERUSER_URL=$(SUPERUSER_URL) SCRATCH_DB=hos_dev docs/build/schema/validate.sh

db-validate: ## schema + structural checks + tenant isolation tests on a throwaway DB
	SUPERUSER_URL=$(SUPERUSER_URL) docs/build/schema/validate.sh

openapi-validate:
	python3 -m openapi_spec_validator docs/build/openapi/openapi.yaml

pack-check: ## docs/contract/screen-map consistency
	python3 docs/build/tools/check_pack.py

lint:
	npm run lint && npm run format:check
arch: ## module boundaries and cycles
	npm run arch
typecheck:
	npm run typecheck
test: ## unit tests
	npm run test
test-int: ## integration tests against the local DB (tenant isolation, authz matrix, idempotency, concurrency)
	npm run test:int
e2e: ## Playwright journeys for the current phase
	npx playwright test --config tests/e2e/playwright.config.ts
deps-age: ## no dependency younger than 14 days
	npm run deps:age
secrets: ## secret scan
	gitleaks detect --source . --config .gitleaks.toml --no-banner
contracts: ## regenerate typed client/validators from OpenAPI
	npm run contracts

verify: pack-check openapi-validate db-validate lint arch typecheck test test-int deps-age secrets ## everything; paste its output in every PR
	@echo "VERIFY OK"
