#!/usr/bin/env python3
"""Regenerate docs/build/DATABASE.md from a migrated scratch DB.
   SUPERUSER_URL=postgresql://postgres:pw@localhost:5432/postgres docs/build/schema/validate.sh   # leaves hos_validate DB in place
   DB_URL=postgresql://postgres:pw@localhost:5432/hos_validate python3 docs/build/tools/gen_database_doc.py"""
import re, glob, subprocess, collections, os, sys
DB = os.environ["DB_URL"]
os.chdir(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "schema"))
phase = {}
for f in sorted(glob.glob("[01][0-9]_*.sql")):
    for t in re.findall(r"CREATE TABLE (\w+)", open(f).read()): phase[t] = int(f[:2])
def q(sql): return subprocess.run(["psql","-X","-At","-F","|",DB,"-c",sql],capture_output=True,text=True,check=True).stdout.strip().splitlines()
cols = collections.defaultdict(list)
for r in q("select table_name,column_name from information_schema.columns where table_schema='public' order by table_name,ordinal_position"):
    t,c = r.split("|"); cols[t].append(c)
guards = collections.defaultdict(list)
for r in q("select c.relname,k.conname,k.contype from pg_constraint k join pg_class c on c.oid=k.conrelid join pg_namespace n on n.oid=c.relnamespace where n.nspname='public' and k.contype in ('x','c') and k.conname !~ '_check[0-9]*$'"):
    t,n,ty = r.split("|"); guards[t].append(("EXCLUDE " if ty=="x" else "CHECK ")+n)
for r in q("select tablename,indexname from pg_indexes where schemaname='public' and indexdef like 'CREATE UNIQUE INDEX%' and indexdef like '%WHERE%'"):
    t,n = r.split("|"); guards[t].append("UNIQUE-PARTIAL "+n)
for r in q("select c.relname,g.tgname from pg_trigger g join pg_class c on c.oid=g.tgrelid join pg_namespace n on n.oid=c.relnamespace where n.nspname='public' and not g.tgisinternal and g.tgname !~ '_ver$'"):
    t,n = r.split("|"); guards[t].append("TRIGGER "+n)
fks = collections.defaultdict(set)
for r in q("select c.relname,p.relname from pg_constraint k join pg_class c on c.oid=k.conrelid join pg_class p on p.oid=k.confrelid join pg_namespace n on n.oid=c.relnamespace where n.nspname='public' and k.contype='f'"):
    a,b = r.split("|"); fks[a].add(b)
head = open("../DATABASE.md").read().split("\n## Phase 01")[0]
TITLES = {1:"Foundation",2:"Platform & subscription",3:"Billing & payments",4:"Hotel PMS",5:"Restaurant POS & QR",6:"Kitchen display",7:"Housekeeping & maintenance",8:"Inventory & procurement",9:"Finance",10:"CRM & loyalty",11:"HR",12:"Reports/BI/integrations"}
L = [head.rstrip(), ""]
for n in range(1,13):
    ts = sorted(t for t,p in phase.items() if p==n)
    f = [x for x in sorted(glob.glob("[01][0-9]_*.sql")) if int(x[:2])==n][0]
    L += [f"## Phase {n:02d} {TITLES[n]}  (`schema/{f}`, {len(ts)} tables)", "", "| table | key columns | guards (DB-enforced) | refs |", "|---|---|---|---|"]
    for t in ts:
        key = ", ".join([x for x in cols[t] if x not in ("tenant_id","version","created_at","updated_at")][:5])
        L.append(f"| {t} | {key} | {'; '.join(guards.get(t,[])) or '-'} | {', '.join(sorted(fks[t]-{t}))[:60] or '-'} |")
    L.append("")
open("../DATABASE.md","w").write("\n".join(L)); print(len(phase),"tables documented")
