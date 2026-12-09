#!/bin/bash
# The kernel's installer runs this as root after it has created the database and the three roles
# (maludb-os.json: database.provision), and again on every later install: that is how an upgrade
# applies new migrations. Idempotent (INS-02).
#   1. applies each db/*.sql not yet recorded in schema_migrations, in order, as postgres
#   2. loads methodology/ into methodology_versions, once per version
# It needs no inference provider and no config/.env (the installer writes that afterwards). The
# installation's key for handoffs is not made here: the application makes it, as its own user.
# Given by the installer: DB_NAME, DB_RW_ROLE, APP_DIR … and, on a database server, PGHOST and its kin.
set -euo pipefail
HERE=$(cd "$(dirname "$0")/.." && pwd)
DB=${DB_NAME:?DB_NAME is not set}
RW=${DB_RW_ROLE:-skilliks_rw}
if [ -n "${PGHOST:-}" ]; then AS=(); else AS=(runuser -u postgres --); fi
PSQL=("${AS[@]}" psql -q -v ON_ERROR_STOP=1 -d "$DB")

"${PSQL[@]}" -c "CREATE TABLE IF NOT EXISTS schema_migrations (filename text PRIMARY KEY, applied_at timestamptz NOT NULL DEFAULT now())" >/dev/null
applied=0
for f in "$HERE"/db/*.sql; do
    name=$(basename "$f")
    if [ "$("${PSQL[@]}" -At -c "SELECT 1 FROM schema_migrations WHERE filename = '$name'")" = 1 ]; then continue; fi
    "${PSQL[@]}" < "$f" >/dev/null          # through stdin: postgres need not be able to read the repository
    "${PSQL[@]}" -c "INSERT INTO schema_migrations (filename) VALUES ('$name')" >/dev/null
    applied=$((applied + 1))
done
"${PSQL[@]}" -c "GRANT SELECT ON schema_migrations TO $RW" >/dev/null
echo "os-provision: $applied migration(s) applied, $(ls "$HERE"/db/*.sql | wc -l) in the repository"

# Where the application's own user keeps what it writes: attachments, handoff packages, its key. Outside the web root.
APP=${APP_DIR:-$HERE}
if [ -d "$APP" ] && [ "$(id -u)" = 0 ]; then
    mkdir -p "$APP/storage/attachments" "$APP/storage/transfers"
    chown -R www-data:www-data "$APP/storage"
    chmod 750 "$APP/storage"
fi

# The methodology: validated and exported by bin/skilliks, loaded once per version. A version already loaded
# with different content is refused: a project keeps the version it started with (NFR-07), so a changed
# methodology needs a new version number. The digest is PostgreSQL's own (sha256 of the jsonb text), the same
# rule bin/seed.php applies.
DOC=$(python3 "$HERE/bin/skilliks" --methodology "$HERE/methodology" export)
state=$(printf '%s\n' "SELECT CASE WHEN m.version IS NULL THEN 'new' WHEN m.digest = encode(sha256(convert_to(x.d::text, 'UTF8')), 'hex') THEN 'same' ELSE 'changed' END || ' ' || (x.d->>'version')
                         FROM (SELECT :'doc'::jsonb AS d) x LEFT JOIN methodology_versions m ON m.version = (x.d->>'version')::int" | "${PSQL[@]}" -At -v doc="$DOC")
case "$state" in
    new\ *)
        printf '%s\n' "INSERT INTO methodology_versions (version, name, document, digest)
                       SELECT (d->>'version')::int, d->>'name', d, encode(sha256(convert_to(d::text, 'UTF8')), 'hex') FROM (SELECT :'doc'::jsonb AS d) x" | "${PSQL[@]}" -v doc="$DOC" >/dev/null
        echo "os-provision: loaded methodology version ${state#new }" ;;
    same\ *) echo "os-provision: methodology version ${state#same } is already loaded" ;;
    *) echo "os-provision: methodology version ${state#changed } is already loaded with different content. Raise 'version' in methodology/methodology.yaml." >&2; exit 1 ;;
esac
