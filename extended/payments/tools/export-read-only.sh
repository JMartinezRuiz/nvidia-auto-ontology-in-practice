#!/bin/bash
# Replays use only synthetic data. Read-only exports; no services restarted.
set -euo pipefail
cd "$(dirname "$0")/.."
umask 077
if ! command -v docker >/dev/null; then export PATH="/opt/homebrew/bin:$PATH"; fi
run() {
 container=$1 db=$2 query=$3 output=$4
 tmp=$(mktemp "${output}.XXXXXX")
 if docker exec -i "$container" sh -c 'exec psql -X -q --csv -v ON_ERROR_STOP=1 -U "$POSTGRES_USER" -d "$1"' sh "$db" <"$query" >"$tmp"; then mv "$tmp" "$output"; else rm -f "$tmp"; return 1; fi
}
MONTH_CONTAINER=payments-lab-month-db-1
MONTH_DB=payments_lab_replay_20261202_extended
QA_CONTAINER=payments-lab-qa-20261201-db-1
QA_DB=payments_lab_replay_20261128
run "$MONTH_CONTAINER" "$MONTH_DB" 01-weekly-swift/raw/order-level-control.sql 01-weekly-swift/raw/order-level-control.csv
run "$MONTH_CONTAINER" "$MONTH_DB" 02-monthly-audit/raw/order-level-control.sql 02-monthly-audit/raw/order-level-control.csv
run "$QA_CONTAINER" "$QA_DB" 03-partial-returns/raw/qualified-documents-control.sql 03-partial-returns/raw/qualified-documents-control.csv
# Replay verbatim model SQL without invoking a model or persisting SQL objects.
rerun_model_sql() {
 container=$1 db=$2 role=$3 src=$4 out=$5
 tmp=$(mktemp "${out}.XXXXXX")
 if { printf "BEGIN READ ONLY;\nSET LOCAL statement_timeout='25s';\nSET LOCAL ROLE %s;\n" "$role"; cat "$src"; printf '\nROLLBACK;\n'; } |
  docker exec -i "$container" sh -c 'exec psql -X -q --csv -v ON_ERROR_STOP=1 -U "$POSTGRES_USER" -d "$1"' sh "$db" >"$tmp"; then mv "$tmp" "$out"; else rm -f "$tmp"; return 1; fi
}
rerun_model_sql "$MONTH_CONTAINER" "$MONTH_DB" ontology_payments_month_reader 01-weekly-swift/raw/generated-as-observed.sql 01-weekly-swift/raw/generated-sql-reexecution.csv
rerun_model_sql "$MONTH_CONTAINER" "$MONTH_DB" ontology_payments_month_reader 02-monthly-audit/raw/generated-as-observed.sql 02-monthly-audit/raw/generated-sql-reexecution.csv
rerun_model_sql "$QA_CONTAINER" "$QA_DB" ontology_payments_qa_reader 03-partial-returns/raw/generated-as-observed.sql 03-partial-returns/raw/generated-sql-reexecution.csv
