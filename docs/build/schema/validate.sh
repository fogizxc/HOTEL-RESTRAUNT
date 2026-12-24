#!/usr/bin/env bash
# Applies 00..12 to a throwaway database, then runs structural checks and the isolation test.
#   SUPERUSER_URL=postgresql://postgres:pw@localhost:5432/postgres ./validate.sh
# Needs: PostgreSQL 15+ (tested on 16), psql. Never point this at a real database: it DROPS $SCRATCH_DB.
set -euo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"
: "${SUPERUSER_URL:=postgresql://postgres@localhost:5432/postgres}"
SCRATCH_DB="${SCRATCH_DB:-hos_validate}"
ROOT_URL="${SUPERUSER_URL%/*}"; DB_URL="$ROOT_URL/$SCRATCH_DB"
P=(psql -X -q -v ON_ERROR_STOP=1)
"${P[@]}" "$SUPERUSER_URL" -c "DROP DATABASE IF EXISTS $SCRATCH_DB" >/dev/null 2>&1
"${P[@]}" "$SUPERUSER_URL" -v owner_pw=scratch_o -v app_pw=scratch_a -v platform_pw=scratch_p -f "$HERE/00_bootstrap_roles.sql" >/dev/null
"${P[@]}" "$SUPERUSER_URL" -c "CREATE DATABASE $SCRATCH_DB OWNER hos_owner" >/dev/null
for f in "$HERE"/[01][0-9]_*.sql; do
  [ "$(basename "$f")" = "00_bootstrap_roles.sql" ] && continue
  PGOPTIONS='-c role=hos_owner' "${P[@]}" "$DB_URL" -f "$f" >/dev/null 2>"$HERE/.err" || { echo "FAIL applying $(basename "$f")"; grep -v NOTICE "$HERE/.err"; exit 1; }
  echo "applied $(basename "$f")"
done
rm -f "$HERE/.err"
PGOPTIONS='-c role=hos_owner' "${P[@]}" "$DB_URL" -f "$HERE/seed_permissions.sql" >/dev/null && echo "applied seed_permissions.sql ($("${P[@]}" -At "$DB_URL" -c 'select count(*) from permissions') permissions)"
"${P[@]}" "$DB_URL" -f "$HERE/checks.sql" 2>&1 | sed -n 's/^psql:.*NOTICE:  //p;s/^NOTICE:  //p;s/^psql:.*ERROR:  /FAIL: /p'
"${P[@]}" "$DB_URL" -f "$HERE/isolation_test.sql" 2>&1 | sed -n 's/^psql:.*NOTICE:  //p;s/^NOTICE:  //p;s/^psql:.*ERROR:/FAIL:/p'
echo "VALIDATE OK"
