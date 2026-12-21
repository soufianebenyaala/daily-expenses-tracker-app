#!/usr/bin/env bash
# Runs the migrations and RLS tests against a throwaway local database.
# Usage: PGURL=postgres://user@localhost/postgres supabase/tests/run_local.sh
set -euo pipefail
here="$(cd "$(dirname "$0")" && pwd)"
db="expenses_rls_test_$$"
psql "$PGURL" -qc "create database $db"
trap 'psql "$PGURL" -qc "drop database if exists $db" >/dev/null' EXIT
url="${PGURL%/*}/$db"
psql "$url" -q -v ON_ERROR_STOP=1 -f "$here/supabase_shim.sql"
for f in "$here"/../migrations/*.sql; do
  psql "$url" -q -v ON_ERROR_STOP=1 -f "$f"
done
psql "$url" -q -v ON_ERROR_STOP=1 -f "$here/rls_test.sql"
psql "$url" -q -v ON_ERROR_STOP=1 -f "$here/category_hierarchy_test.sql"
psql "$url" -q -v ON_ERROR_STOP=1 -f "$here/default_categories_test.sql"
