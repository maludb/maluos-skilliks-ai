#!/bin/bash
# Phase 2 (slice 0): sign-on, the guard, the shell, health and the idempotent seed, proven with no
# kernel (maludb-os-integration: testing-without-a-kernel.md). A scratch database, PHP's own server
# behind -t html tests/router.php, hand-offs signed the kernel's way by bin/dev_handoff.php.
# Needs sudo to postgres. Leaves nothing behind but the three skilliks_* roles.
#   tests/phase2/run.sh
set -uo pipefail
cd "$(dirname "$0")/../.."
DB=skilliks_phase2_$$
ROLE=skilliks_phase2_$$
PORT=$((20000 + RANDOM % 20000))
TMP=$(mktemp -d)
PG=(sudo -n -u postgres psql -q -v ON_ERROR_STOP=1)
pass=0; fail=0
ok()  { pass=$((pass + 1)); echo "ok   $1"; }
bad() { fail=$((fail + 1)); echo "FAIL $1"; }
check() { if [ "$2" = "$3" ]; then ok "$1"; else bad "$1 (got '$2', wanted '$3')"; fi; }
cleanup() {
    [ -n "${SERVER:-}" ] && kill "$SERVER" 2>/dev/null
    sudo -n -u postgres dropdb --if-exists "$DB"
    "${PG[@]}" -d postgres -c "DROP ROLE IF EXISTS $ROLE" >/dev/null 2>&1
    rm -rf "$TMP"
}
trap cleanup EXIT

sudo -n -u postgres createdb "$DB"
# As the kernel's installer does it: the provision script, as root, before any config exists. Twice (INS-02).
p1=$(sudo -n env DB_NAME="$DB" DB_RW_ROLE=skilliks_rw APP_DIR="$TMP/no-app" bash deploy/os-provision.sh 2>&1)
p2=$(sudo -n env DB_NAME="$DB" DB_RW_ROLE=skilliks_rw APP_DIR="$TMP/no-app" bash deploy/os-provision.sh 2>&1)
case "$p1" in *"17 migration(s) applied"*"loaded methodology version 2"*) ok "provision applies the migrations and loads the methodology";; *) bad "provision: $p1";; esac
case "$p2" in *"0 migration(s) applied"*"version 2 is already loaded"*) ok "a second provision applies nothing";; *) bad "second provision: $p2";; esac
PW=$(openssl rand -hex 16)
# A login for this run only, with the writer's privileges; the real role's password is the installer's.
"${PG[@]}" -d "$DB" -c "CREATE ROLE $ROLE LOGIN PASSWORD '$PW' IN ROLE skilliks_rw" >/dev/null

export APP_ENV=dev APP_DEBUG=0 APP_KEY=skilliks APP_URL="http://127.0.0.1:$PORT"
export DB_HOST=127.0.0.1 DB_PORT=5432 DB_NAME="$DB" DB_USER="$ROLE" DB_PASSWORD="$PW"
export ACTION_TOKEN_KEY=$(openssl rand -hex 32) ACTIONS_RELAY_KEY=$(openssl rand -hex 32)
export OS_INTERNAL_URL=http://127.0.0.1:9 OS_LAUNCHER_URL=http://launcher.invalid/ OS_APPLICATION_TOKEN=none
export INSTANCE_KEY_PATH="$TMP/instance.key" SKILLIKS_MODE=consultant
sql() { "${PG[@]}" -At -d "$DB" -c "$1"; }

# --- the seed is idempotent and needs no inference (INS-02, AT-04) ---
first=$(php bin/seed.php 2>&1); second=$(php bin/seed.php 2>&1)
case "$first" in *"created the installation key"*"set the mode to consultant"*) ok "the application's own seed makes the key and sets the mode";; *) bad "first seed: $first";; esac
check "a second seed does nothing" "$second" "seed: nothing to do."
check "one methodology version" "$(sql 'SELECT count(*) FROM methodology_versions')" 1
check "17 migrations recorded" "$(sql 'SELECT count(*) FROM schema_migrations')" 17
check "79 questions in the loaded methodology" "$(sql "SELECT sum(jsonb_array_length(s->'questions')) FROM methodology_versions, jsonb_array_elements(document->'areas') a, jsonb_array_elements(a->'survey') s")" 79
check "the key file is private" "$(stat -c %a "$TMP/instance.key")" 600
check "no private key in the database" "$(sql "SELECT count(*) FROM instance_identity WHERE private_key_ref LIKE '%instance.key' AND public_key IS NOT NULL")" 1

php -S "127.0.0.1:$PORT" -t html tests/router.php >"$TMP/server.log" 2>&1 &
SERVER=$!
for i in $(seq 1 50); do curl -s -o /dev/null "http://127.0.0.1:$PORT/api/v1/health" && break; sleep 0.1; done
U="http://127.0.0.1:$PORT"
code() { curl -s -o /dev/null -w '%{http_code}' "$@"; }

# --- health answers without a session ---
h=$(curl -s "$U/api/v1/health")
check "health is ok" "$(echo "$h" | php -r '$d=json_decode(stream_get_contents(STDIN),true); echo ($d["ok"]??false) ? "ok" : "no";')" ok
check "health reports the methodology version" "$(echo "$h" | php -r '$d=json_decode(stream_get_contents(STDIN),true); echo $d["methodology_version"]??"";')" 2

# --- nobody reaches a screen without a session ---
check "no session: redirected to the kernel's launcher" "$(curl -s -o /dev/null -w '%{redirect_url}' "$U/")" "http://launcher.invalid/launcher?app=skilliks"
check "no session: settings redirected too" "$(code "$U/settings/")" 302
check "no session: a write is refused before anything else" "$(code -X POST "$U/settings/save.php")" 403
check "there is no login form" "$(curl -s -o /dev/null -w '%{redirect_url}' "$U/login.php")" "http://launcher.invalid/launcher?app=skilliks"

# --- a hand-off signed the kernel's way signs a person in; once ---
J="$TMP/admin.jar"
url=$(php bin/dev_handoff.php 1)
check "hand-off accepted" "$(code -c "$J" "$url")" 302
check "the same hand-off again is refused (single use)" "$(code "$url")" 403
page=$(curl -s -b "$J" "$U/")
case "$page" in *'id="my-work-empty"'*) ok "My Work renders, empty";; *) bad "My Work did not render";; esac
case "$page" in *'data-screen="my-work"'*'id="assistant-bar"'*) ok "the shell carries the screen stamp and the command bar";; *) bad "shell markers missing";; esac
case "$page" in *'<title>My Work · Implementation Manager</title>'*) ok "the application is named from its settings";; *) bad "title: $(echo "$page" | grep -o '<title>[^<]*</title>')";; esac
check "the mirror holds the member, with the kernel's roles" "$(sql "SELECT display_name || '/' || array_to_string(roles, ',') FROM members WHERE id = 1")" "Ada Admin/skilliks_admin"
check "sign-on is logged" "$(sql "SELECT count(*) FROM activity_log WHERE action = 'member.sign_on' AND actor_member_id = 1")" 1
check "the screen view is logged" "$(sql "SELECT count(*) FROM activity_log WHERE action = 'screen.view' AND screen = 'my-work'")" 1

# --- refusals: wrong audience, bad signature, expired, no grant ---
wrong=$(APP_KEY=other php bin/dev_handoff.php 1)
check "a hand-off for another application is refused (audience)" "$(code "$wrong")" 403
forged=$(ACTION_TOKEN_KEY=$(openssl rand -hex 32) php bin/dev_handoff.php 1)
check "a hand-off signed with another key is refused" "$(code "$forged")" 403
check "a member with no grant is refused" "$(code "$(php bin/dev_handoff.php 9)")" 403
check "every refusal is logged, none says why to the caller" "$(sql "SELECT count(*) FROM activity_log WHERE action = 'member.sign_on.refused'")" 4

# --- the administrator's screens; a participant is refused them, and it is logged ---
check "admin opens Settings" "$(code -b "$J" "$U/settings/")" 200
check "admin opens Health" "$(code -b "$J" "$U/settings/health")" 200
check "admin opens Tokens" "$(code -b "$J" "$U/settings/tokens/")" 200
check "a stub screen renders" "$(code -b "$J" "$U/organizations")" 200
part=$(curl -s -D "$TMP/h.txt" -b "$J" -H 'HX-Request: true' "$U/settings/health")
case "$part" in *'<!DOCTYPE'*) bad "an HTMX request got the whole layout";; *'id="health-table"'*'id="left-sidenav-list" hx-swap-oob="innerHTML"'*'id="nav-health"'*) ok "an HTMX request gets the partial and the sidebar out of band";; *) bad "HTMX partial";; esac
case "$(grep -i '^X-Screen:' "$TMP/h.txt")" in *'%22screen%22%3A%22health%22'*) ok "the partial carries the screen stamp";; *) bad "X-Screen header: $(grep -i '^X-Screen:' "$TMP/h.txt")";; esac
check "the command bar answers when the kernel is away, as an answer" "$(curl -s -b "$J" -X POST -H "X-CSRF-Token: $(curl -s -b "$J" "$U/" | grep -o 'id="csrf-token-meta" content="[a-f0-9]*"' | grep -o '[a-f0-9]\{64\}')" -d 'message=What is waiting for me?' "$U/assistant/message.php" | grep -c 'still works by hand')" 1
case "$(curl -s -b "$J" "$U/settings/health")" in *'id="health-row-methodology"'*'>2<'*) ok "Health shows the methodology version";; *) bad "health screen";; esac
P="$TMP/alice.jar"
curl -s -o /dev/null -c "$P" "$(php bin/dev_handoff.php 3)"
check "a participant opens My Work" "$(code -b "$P" "$U/")" 200
check "a participant is refused Settings" "$(code -b "$P" "$U/settings/")" 403
case "$(curl -s -b "$P" "$U/")" in *'id="nav-settings"'*) bad "a participant sees the Settings link";; *) ok "a participant's sidebar has no Settings";; esac

# --- a write needs the CSRF token; with it, it is saved and logged ---
check "a write without the CSRF token is refused" "$(code -b "$J" -X POST -d 'display_name=X' "$U/settings/save.php")" 403
csrf=$(curl -s -b "$J" "$U/settings/" | grep -o 'name="csrf_token" value="[a-f0-9]*"' | head -1 | grep -o '[a-f0-9]\{64\}')
check "settings saved" "$(code -b "$J" -X POST -d "csrf_token=$csrf" -d 'display_name=Skilliks AI' -d 'mode=consultant' -d 'timezone=UTC' -d 'iteration_length_days=14' -d 'attachment_max_mb=25' "$U/settings/save.php")" 302
check "the name changed" "$(sql 'SELECT display_name FROM app_settings')" "Skilliks AI"
check "the change is logged with before and after" "$(sql "SELECT before->>'display_name' || ' > ' || (after->>'display_name') FROM activity_log WHERE action = 'settings.save'")" "Implementation Manager > Skilliks AI"
check "an invalid setting is refused" "$(code -b "$J" -X POST -d "csrf_token=$csrf" -d 'display_name=Skilliks AI' -d 'mode=consultant' -d 'timezone=Mars/Phobos' -d 'iteration_length_days=14' -d 'attachment_max_mb=25' "$U/settings/save.php")" 422

# --- the directory: a revoked grant shuts every door within one sync ---
php bin/directory_sync.php --from-file bin/dev_directory.json >/dev/null 2>&1
check "after a sync the participant still works" "$(code -b "$P" "$U/")" 200
php -r '$f=json_decode(file_get_contents("bin/dev_directory.json"),true); foreach ($f["feed"]["access"] as &$a) { if ($a["member_id"]===3) { $a["capability"]=null; $a["roles"]=[]; $a["role"]=null; } } $f["feed"]["next"]="2026-01-02T00:00:00.000000Z"; file_put_contents($argv[1], json_encode($f));' "$TMP/revoked.json"
php bin/directory_sync.php --from-file "$TMP/revoked.json" >/dev/null 2>&1
check "revoked in the directory: the next request leaves" "$(code -b "$P" "$U/")" 302
check "the session was ended by the directory" "$(sql "SELECT ended_by FROM member_sessions WHERE member_id = 3")" directory

# --- the kernel's sign-out notice ends every session of the member ---
now=$(date +%s)
notice="1.$now.skilliks"
mac=$(printf 'sso-logout:%s' "$notice" | openssl dgst -sha256 -hmac "$ACTION_TOKEN_KEY" | sed 's/^.* //')
check "the sign-out notice is accepted" "$(code -X POST -d "notice=$notice.$mac" "$U/sso/logout")" 204
check "the admin's session is over" "$(code -b "$J" "$U/")" 302
check "a forged notice changes nothing and says nothing" "$(code -X POST -d "notice=$notice.deadbeef" "$U/sso/logout")" 204

# --- no PHP error reached the log ---
if grep -qiE "PHP (Warning|Fatal|Parse|Notice|Deprecated)|Uncaught" "$TMP/server.log"; then bad "PHP errors in the server log"; grep -iE "PHP (Warning|Fatal|Parse|Notice|Deprecated)|Uncaught" "$TMP/server.log" | sort | uniq -c | head -8; else ok "no PHP errors in the server log"; fi

echo "$pass passed, $fail failed"
[ "$fail" = 0 ]
