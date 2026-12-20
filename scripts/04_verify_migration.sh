#!/usr/bin/env bash
# Step 6: compare source and target. Exits with an error if anything differs.
# Checks the number of tables, views, functions and sequences, and the exact
# row count of every table.
source "$(dirname "$0")/common.sh"

: "${AZ_ADMIN_PASSWORD:?Export AZ_ADMIN_PASSWORD before running this script}"
SRC_PASSWORD="${PGPASSWORD:-}"

OBJECTS_SQL="
SELECT 'tables', count(*) FROM information_schema.tables
 WHERE table_schema = 'public' AND table_type = 'BASE TABLE'
UNION ALL SELECT 'views', count(*) FROM information_schema.views WHERE table_schema = 'public'
UNION ALL SELECT 'functions', count(*) FROM pg_proc p JOIN pg_namespace n ON n.oid = p.pronamespace
 WHERE n.nspname = 'public'
UNION ALL SELECT 'sequences', count(*) FROM information_schema.sequences WHERE sequence_schema = 'public'
ORDER BY 1;"

# One query per database that counts every table exactly (not the planner estimate).
ROWS_SQL="
SELECT string_agg(format('SELECT %L AS t, count(*) AS n FROM public.%I', tablename, tablename),
                  ' UNION ALL ' ORDER BY tablename)
FROM pg_tables WHERE schemaname = 'public';"

run() { # run <conn> <password> <sql>
  PGPASSWORD="$2" psql "$1" --no-psqlrc -X -A -t -F $'\t' -v ON_ERROR_STOP=1 -c "$3"
}

snapshot() { # snapshot <conn> <password>
  run "$1" "$2" "$OBJECTS_SQL"
  local q
  q="$(run "$1" "$2" "$ROWS_SQL")"
  [[ -n "$q" ]] && run "$1" "$2" "$q ORDER BY 1"
}

SRC_OUT="$(mktemp)"; AZ_OUT="$(mktemp)"
trap 'rm -f "$SRC_OUT" "$AZ_OUT"' EXIT

log "Reading source ($SRC_HOST)"
snapshot "$SRC_CONN" "$SRC_PASSWORD" > "$SRC_OUT"
log "Reading target ($AZ_HOST)"
snapshot "$AZ_CONN" "$AZ_ADMIN_PASSWORD" > "$AZ_OUT"

printf '\n%-28s %12s %12s\n' "object / table" "source" "azure"
join -t $'\t' -a1 -a2 -e MISSING -o 0,1.2,2.2 <(sort "$SRC_OUT") <(sort "$AZ_OUT") |
  awk -F'\t' '{ flag = ($2 == $3) ? "" : "  <-- differs"; printf "%-28s %12s %12s%s\n", $1, $2, $3, flag }'

if diff -q <(sort "$SRC_OUT") <(sort "$AZ_OUT") > /dev/null; then
  log "OK: source and Azure match"
else
  log "MISMATCH: see the rows marked above" >&2
  exit 1
fi
