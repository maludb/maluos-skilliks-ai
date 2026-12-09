#!/bin/bash
# Phase 1: load db/*.sql into a scratch database, as the installer does (as postgres, in order), and
# run the schema's own rules. Needs sudo to postgres. Leaves nothing behind but the three roles.
#   tests/phase1/run.sh
set -euo pipefail
cd "$(dirname "$0")/../.."
DB=skilliks_phase1_$$
PSQL=(sudo -n -u postgres psql -q -v ON_ERROR_STOP=1)
trap 'sudo -n -u postgres dropdb --if-exists "$DB"' EXIT
sudo -n -u postgres createdb "$DB"
for f in db/*.sql; do "${PSQL[@]}" -d "$DB" -f "$f" >/dev/null; done
tables=$("${PSQL[@]}" -At -d "$DB" -c "SELECT count(*) FROM information_schema.tables WHERE table_schema = 'public' AND table_type = 'BASE TABLE'")
echo "loaded $(ls db/*.sql | wc -l) migrations, $tables tables"
out=$("${PSQL[@]}" -d "$DB" -f tests/phase1/checks.sql 2>&1) || { echo "$out"; echo "FAILED"; exit 1; }
echo "$out" | grep -o 'ok [0-9].*'
[ "$(echo "$out" | grep -c 'ok [0-9]')" = 9 ] || { echo "$out"; echo "FAILED: expected 9 passes"; exit 1; }
echo "PASS"
