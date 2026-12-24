#!/usr/bin/env python3
"""Consistency checks for the Opus pack. Run from repo root: python3 docs/build/tools/check_pack.py"""
import csv, os, re, sys, glob
try:
    import yaml
except ImportError:
    sys.exit("pip install pyyaml")
root = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", "..", ".."))
os.chdir(root)
errs = []
def err(m): errs.append(m)
# 1. OpenAPI permissions are seeded and in the RBAC matrix
spec = yaml.safe_load(open("docs/build/openapi/openapi.yaml"))
perms = set(); ops = []
for p, item in spec["paths"].items():
    for m, o in item.items():
        ops.append(o["operationId"])
        x = o.get("x-permission")
        if not x: err(f"{o['operationId']}: no x-permission")
        elif x not in ("public", "authenticated") and not x.startswith(("guest:", "webhook:")): perms.add(x)
seed = open("docs/build/schema/seed_permissions.sql").read()
seeded = set(re.findall(r"\('([a-z_.]+)','", seed))
for x in sorted(perms - seeded): err(f"permission not seeded: {x}")
matrix = {r["permission"] for r in csv.DictReader(open("docs/build/rbac_matrix.csv"))}
for x in sorted(perms - matrix): err(f"permission not in rbac_matrix.csv: {x}")
if len(ops) != len(set(ops)): err("duplicate operationId")
# 2. Screen map: every inventory screen mapped once, html exists, permission valid, phase file exists
inv = list(csv.DictReader(open("frontend/SCREEN-INVENTORY.csv", encoding="utf-8-sig")))
smap = list(csv.DictReader(open("docs/build/SCREEN_MAP.csv")))
mapped = {r["folder"] for r in smap if r["status"] != "MISSING"}
for r in inv:
    if r["screen_folder"] not in mapped: err(f"screen unmapped: {r['screen_folder']}")
for r in smap:
    if r["status"] != "MISSING" and not os.path.exists(r["html_path"]): err(f"html missing: {r['html_path']}")
    pm = r["permission"]
    if pm not in perms and pm not in ("public", "authenticated") and not pm.startswith("guest:"): err(f"{r['route']}: unknown permission {pm}")
    if not os.path.exists(f"docs/build/screens/phase-{int(r['phase']):02d}.md"): err(f"no screen file for phase {r['phase']}")
routes = [r["route"] for r in smap]
if len(routes) != len(set(routes)): err("duplicate routes in SCREEN_MAP.csv: " + ", ".join(sorted({x for x in routes if routes.count(x) > 1})))
# 3. Phase files reference existing schema files
for f in sorted(glob.glob("docs/build/phases/phase-*.md")):
    t = open(f).read()
    for s in re.findall(r"`schema/([\w.]+)", t):
        if not os.path.exists(f"docs/build/schema/{s}"): err(f"{f}: missing schema file {s}")
# 4. Every relative path in markdown docs exists
paths_re = re.compile(r"`((?:docs|handoff|frontend|\.github)/[\w./\-<>*{}]+|CLAUDE\.md|AGENTS\.md|README\.md|\.env\.example)`")
for f in glob.glob("docs/build/**/*.md", recursive=True) + ["CLAUDE.md", "AGENTS.md", "README.md"]:
    base = os.path.dirname(f)
    t = open(f).read()
    for m in paths_re.findall(t):
        if any(c in m for c in "<>*{}") or "NN" in m: continue
        if not os.path.exists(m): err(f"{f}: path does not exist: {m}")
    for m in re.findall(r"\]\(([^)#\s]+)\)", t):
        if m.startswith(("http", "mailto")): continue
        if not os.path.exists(os.path.normpath(os.path.join(base, m))): err(f"{f}: broken link {m}")
# 5. Relative paths in docs written relative to docs/build (e.g. `schema/x.sql`, `openapi/openapi.yaml`)
rel_re = re.compile(r"`((?:schema|openapi|phases|screens|security|tools)/[\w.\-]+)`")
for f in glob.glob("docs/build/**/*.md", recursive=True):
    for m in [x for x in rel_re.findall(open(f).read()) if "NN" not in x]:
        if not os.path.exists(f"docs/build/{m}"): err(f"{f}: relative path missing: {m}")

# 7. Scaffold files exist and parse; Makefile has the verify chain; workflows are valid YAML
import json
for f in ["Makefile","package.json","tsconfig.base.json","eslint.config.js",".dependency-cruiser.cjs",".gitleaks.toml",".npmrc",".nvmrc","Dockerfile","infra/local/docker-compose.yml","scripts/check-dependency-age.mjs","SECURITY.md",".github/CODEOWNERS",".github/workflows/verify.yml",".github/dependabot.yml"]:
    if not os.path.exists(f): err(f"scaffold file missing: {f}")
for f in ["package.json","tsconfig.base.json",".prettierrc.json"]:
    try: json.load(open(f))
    except Exception as e: err(f"{f}: invalid JSON ({e})")
for f in glob.glob(".github/workflows/*.yml")+["infra/local/docker-compose.yml",".github/dependabot.yml"]:
    try: yaml.safe_load(open(f))
    except Exception as e: err(f"{f}: invalid YAML ({e})")
mk=open("Makefile").read()
m=re.search(r"^verify:(.*?)##",mk,re.M)
for t in ["pack-check","openapi-validate","db-validate","lint","arch","typecheck","test","test-int","deps-age","secrets"]:
    if not m or t not in m.group(1).split(): err(f"Makefile verify does not include {t}")

# 6. CLAUDE.md size
n = len(open("CLAUDE.md").read().splitlines())
if n >= 60: err(f"CLAUDE.md has {n} lines (limit 60)")
print(f"operations={len(ops)} permissions={len(perms)} screens={len(smap)} CLAUDE.md_lines={n}")
if errs:
    print(f"FAIL ({len(errs)}):"); [print(" -", e) for e in errs[:60]]; sys.exit(1)
print("PACK CHECK OK")
