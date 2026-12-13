#!/usr/bin/env bash
# Phase 1 API smoke test.
#
# Requires an isolated API instance backed by a freshly migrated, empty database.
# The script refuses to run when a supervisor already exists, which prevents
# accidental use against the development database.
#
# Usage:
#   API_BASE=http://127.0.0.1:8001 ./tests/e2e/phase1-api-smoke.sh
set -euo pipefail

API_BASE="${API_BASE:-http://127.0.0.1:8001}"
SUPERVISOR_USERNAME="${SUPERVISOR_USERNAME:-e2e-supervisor}"
SUPERVISOR_PASSWORD="${SUPERVISOR_PASSWORD:-e2e-supervisor-pass}"
GUARD_USERNAME="${GUARD_USERNAME:-e2e-guard}"
GUARD_PASSWORD="${GUARD_PASSWORD:-e2e-guard-pass}"
ORIGIN="${ORIGIN:-http://127.0.0.1:5173}"

WORKDIR="$(mktemp -d)"
trap 'rm -rf "$WORKDIR"' EXIT
JAR="$WORKDIR/session-cookies.txt"
GUARD_JAR="$WORKDIR/guard-cookies.txt"
touch "$JAR" "$GUARD_JAR"
BODY_FILE="$WORKDIR/body.json"
PASS=0
FAIL=0
STATUS=""
BODY=""

say() { printf '%s\n' "$*"; }
fail_msg() { FAIL=$((FAIL + 1)); printf 'FAIL %s\n%s\n' "$1" "${2:-}"; }
pass_msg() { PASS=$((PASS + 1)); printf 'PASS %s\n' "$1"; }

current_xsrf() {
  local jar="${1:-$JAR}"
  python3 - "$jar" <<'PY'
import sys, urllib.parse
value = ""
with open(sys.argv[1], encoding="utf-8") as jar:
    for line in jar:
        parts = line.rstrip("\n").split("\t")
        if len(parts) == 7 and parts[5] == "XSRF-TOKEN":
            value = parts[6]
print(urllib.parse.unquote(value))
PY
}

request() {
  local method="$1" path="$2" data="${3-}"
  local -a args=(
    -sS -o "$BODY_FILE" -w '%{http_code}' -X "$method" "$API_BASE$path"
    -H 'Accept: application/json'
    -H 'Content-Type: application/json'
    -H "Origin: $ORIGIN"
    -H "Referer: $ORIGIN/"
    -H "X-Requested-With: XMLHttpRequest"
    -b "$JAR" -c "$JAR"
  )
  local xsrf
  xsrf="$(current_xsrf)"
  if [ -n "$xsrf" ]; then
    args+=(-H "X-XSRF-TOKEN: $xsrf")
  fi
  if [ -n "$data" ]; then
    args+=(-d "$data")
  fi
  STATUS="$(curl "${args[@]}")"
  BODY="$(cat "$BODY_FILE")"
}

refresh_csrf() {
  curl -sS -o /dev/null -c "$JAR" -b "$JAR" \
    -H "Origin: $ORIGIN" -H "Referer: $ORIGIN/" \
    "$API_BASE/sanctum/csrf-cookie"
}

check_status() {
  local name="$1" expected="$2"
  if [ "$STATUS" = "$expected" ]; then
    pass_msg "$name (HTTP $STATUS)"
  else
    fail_msg "$name: expected HTTP $expected, got $STATUS" "$BODY"
  fi
}

check_json() {
  local name="$1" expr="$2" expected="$3" actual
  actual="$(printf '%s' "$BODY" | jq -cr "$expr" 2>/dev/null || true)"
  if [ "$actual" = "$expected" ]; then
    pass_msg "$name ($expr=$actual)"
  else
    fail_msg "$name: expected $expr=$expected, got '$actual'" "$BODY"
  fi
}

json_field() { printf '%s' "$BODY" | jq -r "$1"; }

say "API base: $API_BASE"

request GET /api/v1/setup/status
check_status "setup status on empty database" 200
check_json "setup required" '.requires_setup' true

if [ "$(json_field '.requires_setup')" != "true" ]; then
  say "ABORT: target database already has a supervisor. Use an isolated, empty database."
  exit 2
fi

refresh_csrf

# --- One-time setup -------------------------------------------------------
request POST /api/v1/setup "{\"name\":\"E2E Supervisor\",\"username\":\"$SUPERVISOR_USERNAME\",\"email\":\"e2e-supervisor@example.test\",\"password\":\"$SUPERVISOR_PASSWORD\",\"password_confirmation\":\"$SUPERVISOR_PASSWORD\"}"
check_status "create first supervisor" 201
check_json "setup user role" '.user.role' supervisor

request GET /api/v1/setup/status
check_json "setup completed" '.requires_setup' false

refresh_csrf
request POST /api/v1/setup "{\"name\":\"Second Supervisor\",\"username\":\"e2e-supervisor-2\",\"password\":\"$SUPERVISOR_PASSWORD\",\"password_confirmation\":\"$SUPERVISOR_PASSWORD\"}"
check_status "second setup is rejected" 423

# --- Session auth ---------------------------------------------------------
refresh_csrf
request POST /api/v1/auth/session-login "{\"login\":\"$SUPERVISOR_USERNAME\",\"password\":\"wrong-password\"}"
check_status "session login rejects invalid password" 401
check_json "invalid credentials code" '.code' INVALID_CREDENTIALS

refresh_csrf
request POST /api/v1/auth/session-login "{\"login\":\"$SUPERVISOR_USERNAME\",\"password\":\"$SUPERVISOR_PASSWORD\"}"
check_status "session login with username" 200
check_json "session login role" '.user.role' supervisor

refresh_csrf
request GET /api/v1/auth/me
check_status "auth me with session cookie" 200
check_json "auth me role" '.data.role' supervisor

# --- Guard management -----------------------------------------------------
refresh_csrf
request POST /api/v1/admin/guards "{\"name\":\"E2E Guard\",\"username\":\"$GUARD_USERNAME\",\"email\":\"e2e-guard@example.test\",\"password\":\"$GUARD_PASSWORD\",\"password_confirmation\":\"$GUARD_PASSWORD\",\"employee_number\":\"E2E-001\",\"hired_at\":\"2026-01-05\"}"
check_status "create guard" 201
GUARD_ID="$(json_field '.data.id')"
check_json "guard role" '.data.role' guard

refresh_csrf
request POST /api/v1/admin/guards "{\"name\":\"Duplicate Guard\",\"username\":\"$GUARD_USERNAME\",\"password\":\"$GUARD_PASSWORD\",\"password_confirmation\":\"$GUARD_PASSWORD\",\"employee_number\":\"E2E-002\"}"
check_status "duplicate guard username rejected" 422

refresh_csrf
request GET /api/v1/admin/guards
check_status "list guards" 200

# --- Location, QR, route and schedule ------------------------------------
refresh_csrf
request POST /api/v1/admin/buildings '{"code":"E2E-B1","name":"Gedung E2E","description":"Fixture uji Phase 1"}'
check_status "create building" 201
BUILDING_ID="$(json_field '.data.id')"

refresh_csrf
request POST /api/v1/admin/zones "{\"building_id\":\"$BUILDING_ID\",\"code\":\"E2E-Z1\",\"name\":\"Lantai E2E\",\"floor_label\":\"1\"}"
check_status "create zone" 201
ZONE_ID="$(json_field '.data.id')"

refresh_csrf
request POST /api/v1/admin/checkpoints "{\"zone_id\":\"$ZONE_ID\",\"code\":\"E2E-C1\",\"name\":\"Pintu E2E\",\"requires_photo\":true,\"selfie_eligible\":true,\"checklist_items\":[{\"item_key\":\"door_locked\",\"label\":\"Pintu terkunci\",\"is_required\":true,\"sort_order\":1}]}"
check_status "create checkpoint with checklist" 201
CHECKPOINT_ID="$(json_field '.data.id')"
check_json "checkpoint requires photo" '.data.requires_photo' true

refresh_csrf
request POST /api/v1/admin/routes "{\"code\":\"E2E-R1\",\"name\":\"Rute E2E\",\"sequence_mode\":\"fixed\",\"estimated_duration_minutes\":30,\"selfie_min\":1,\"selfie_max\":2,\"checkpoints\":[{\"checkpoint_id\":\"$CHECKPOINT_ID\",\"sequence_order\":1,\"is_required\":true}]}"
check_status "create fixed route" 201
ROUTE_ID="$(json_field '.data.id')"

refresh_csrf
request POST /api/v1/admin/shifts '{"code":"E2E-SHIFT","name":"Shift E2E","starts_at":"08:00","ends_at":"16:00"}'
check_status "create shift" 201
SHIFT_ID="$(json_field '.data.id')"

refresh_csrf
request POST /api/v1/admin/schedules "{\"shift_id\":\"$SHIFT_ID\",\"duty_date\":\"2026-12-10\",\"status\":\"published\"}"
check_status "create published schedule" 201
SCHEDULE_ID="$(json_field '.data.id')"

refresh_csrf
request POST /api/v1/admin/assignments "{\"schedule_id\":\"$SCHEDULE_ID\",\"guard_user_id\":\"$GUARD_ID\",\"route_id\":\"$ROUTE_ID\"}"
check_status "assign guard to schedule" 201
ASSIGNMENT_ID="$(json_field '.data.id')"

refresh_csrf
request POST /api/v1/admin/assignments "{\"schedule_id\":\"$SCHEDULE_ID\",\"guard_user_id\":\"$GUARD_ID\",\"route_id\":\"$ROUTE_ID\"}"
check_status "overlapping assignment rejected" 422

refresh_csrf
request GET "/api/v1/admin/schedules?from=2026-12-10&to=2026-12-10"
check_status "list schedules" 200
check_json "schedule is listed" '.data[0].id' "$SCHEDULE_ID"

# --- QR issue and rotation ------------------------------------------------
refresh_csrf
request POST "/api/v1/admin/checkpoints/$CHECKPOINT_ID/qr-codes" '{}'
check_status "issue QR version 1" 201
QR_V1_ID="$(json_field '.data.id')"
check_json "QR version 1" '.data.version' 1

refresh_csrf
request POST "/api/v1/admin/checkpoints/$CHECKPOINT_ID/qr-codes" '{}'
check_status "issue QR version 2" 201
QR_V2_ID="$(json_field '.data.id')"
check_json "QR version 2" '.data.version' 2

refresh_csrf
request GET "/api/v1/admin/checkpoints/$CHECKPOINT_ID/qr-codes"
check_status "list QR versions" 200
check_json "both QR versions listed" '[.data[].version] | sort' '[1,2]'

refresh_csrf
request POST "/api/v1/admin/qr-codes/$QR_V2_ID/revoke" '{}'
check_status "revoke QR version 2" 200

# --- Monitoring lists -----------------------------------------------------
for path in \
  /api/v1/admin/duty-sessions \
  /api/v1/admin/patrol-sessions \
  /api/v1/admin/incidents \
  /api/v1/admin/incident-priorities \
  /api/v1/admin/face-verifications/review-queue \
  /api/v1/admin/audit-logs; do
  refresh_csrf
  request GET "$path"
  check_status "monitoring endpoint $path" 200
done

refresh_csrf
request GET /api/v1/admin/devices
check_status "admin lists devices" 200

# --- Guard token and incident flow ---------------------------------------
# Guard session-login uses its own cookie jar so the supervisor session stays intact.
curl -sS -o /dev/null -c "$GUARD_JAR" -b "$GUARD_JAR" \
  -H "Origin: $ORIGIN" -H "Referer: $ORIGIN/" \
  "$API_BASE/sanctum/csrf-cookie"
GUARD_XSRF="$(current_xsrf "$GUARD_JAR")"
GUARD_SESSION_STATUS="$(curl -sS -o "$BODY_FILE" -w '%{http_code}' -X POST \
  "$API_BASE/api/v1/auth/session-login" \
  -H 'Accept: application/json' -H 'Content-Type: application/json' \
  -H "Origin: $ORIGIN" -H "Referer: $ORIGIN/" \
  -H "X-XSRF-TOKEN: $GUARD_XSRF" \
  -b "$GUARD_JAR" -c "$GUARD_JAR" \
  -d "{\"login\":\"$GUARD_USERNAME\",\"password\":\"$GUARD_PASSWORD\"}")"
say "INFO guard session-login returned HTTP $GUARD_SESSION_STATUS (dashboard router must reject guard routes; browser check required)"

request POST /api/v1/auth/login "{\"login\":\"$GUARD_USERNAME\",\"password\":\"$GUARD_PASSWORD\",\"device_name\":\"E2E device\",\"device\":{\"device_uuid\":\"e7e7e7e7-1111-4222-8333-444444444444\",\"device_name\":\"E2E Pixel\",\"platform\":\"android\",\"manufacturer\":\"Google\",\"model\":\"Pixel E2E\",\"app_version\":\"1.0.0-e2e\"}}"
check_status "guard token login" 200
GUARD_TOKEN="$(json_field '.token')"
GUARD_DEVICE_ID="$(json_field '.device.id')"
check_json "guard token role" '.user.role' guard

refresh_csrf
request GET /api/v1/admin/devices
check_json "device app version exposed" '[.data[]? | select(.device_name == "E2E Pixel")][0].app_version' '1.0.0-e2e'

# --- Patrol fixture for the browser detail page --------------------------
refresh_csrf
request POST /api/v1/admin/shifts '{"code":"E2E-24H","name":"Shift 24 jam","starts_at":"00:00","ends_at":"23:59"}'
check_status "create 24h shift" 201
DAY_SHIFT_ID="$(json_field '.data.id')"

refresh_csrf
request POST /api/v1/admin/schedules "{\"shift_id\":\"$DAY_SHIFT_ID\",\"duty_date\":\"$(date -u +%F)\",\"status\":\"published\"}"
check_status "create today schedule" 201
DAY_SCHEDULE_ID="$(json_field '.data.id')"

refresh_csrf
request POST /api/v1/admin/assignments "{\"schedule_id\":\"$DAY_SCHEDULE_ID\",\"guard_user_id\":\"$GUARD_ID\",\"route_id\":\"$ROUTE_ID\"}"
check_status "assign guard to today" 201
DAY_ASSIGNMENT_ID="$(json_field '.data.id')"

STATUS="$(curl -sS -o "$BODY_FILE" -w '%{http_code}' -X POST "$API_BASE/api/v1/duty-sessions/start" \
  -H 'Accept: application/json' -H 'Content-Type: application/json' -H "Authorization: Bearer $GUARD_TOKEN" \
  -d "{\"assignment_id\":\"$DAY_ASSIGNMENT_ID\"}")"
BODY="$(cat "$BODY_FILE")"
check_status "guard starts duty" 201
DUTY_ID="$(json_field '.data.id')"

STATUS="$(curl -sS -o "$BODY_FILE" -w '%{http_code}' -X POST "$API_BASE/api/v1/patrol-sessions" \
  -H 'Accept: application/json' -H 'Content-Type: application/json' -H "Authorization: Bearer $GUARD_TOKEN" \
  -d "{\"duty_session_id\":\"$DUTY_ID\"}")"
BODY="$(cat "$BODY_FILE")"
check_status "guard starts patrol" 201

STATUS="$(curl -sS -o "$BODY_FILE" -w '%{http_code}' "$API_BASE/api/v1/admin/guards" \
  -H 'Accept: application/json' -H "Authorization: Bearer $GUARD_TOKEN")"
BODY="$(cat "$BODY_FILE")"
check_status "guard token blocked from admin guards" 403

STATUS="$(curl -sS -o "$BODY_FILE" -w '%{http_code}' -X POST "$API_BASE/api/v1/incidents" \
  -H 'Accept: application/json' -H 'Content-Type: application/json' -H "Authorization: Bearer $GUARD_TOKEN" \
  -d "{\"title\":\"Pintu darurat terbuka\",\"description\":\"Ditemukan saat patroli malam.\",\"category\":\"SUSPICIOUS\",\"priority\":\"high\",\"building_id\":\"$BUILDING_ID\",\"zone_id\":\"$ZONE_ID\",\"checkpoint_id\":\"$CHECKPOINT_ID\"}")"
BODY="$(cat "$BODY_FILE")"
check_status "guard creates incident" 201
INCIDENT_ID="$(json_field '.data.id')"

refresh_csrf
request GET /api/v1/admin/incidents
check_status "admin lists incidents" 200
check_json "incident is listed" '[.data[]? | select(.id == "'"$INCIDENT_ID"'")] | length' 1

refresh_csrf
request PATCH "/api/v1/admin/incidents/$INCIDENT_ID/priority" '{"priority":"urgent"}'
check_status "priority change requires reason" 422

refresh_csrf
request PATCH "/api/v1/admin/incidents/$INCIDENT_ID/priority" '{"priority":"urgent","reason":"Keselamatan penghuni gedung terancam."}'
check_status "priority change with reason" 200
check_json "incident priority updated" '.data.priority.code' urgent

refresh_csrf
request PATCH "/api/v1/admin/incidents/$INCIDENT_ID/status" '{"status":"verified","note":"Diverifikasi oleh supervisor E2E."}'
check_status "incident status update" 200
check_json "incident status verified" '.data.status' verified

# --- PDF versions ---------------------------------------------------------
refresh_csrf
request POST "/api/v1/admin/incidents/$INCIDENT_ID/documents" '{}'
check_status "generate PDF version 1" 201
DOC1_ID="$(json_field '.data.id')"
check_json "PDF version 1" '.data.version' 1

refresh_csrf
request POST "/api/v1/admin/incidents/$INCIDENT_ID/documents" '{}'
check_status "generate PDF version 2" 201
DOC2_ID="$(json_field '.data.id')"
check_json "PDF version 2" '.data.version' 2

refresh_csrf
request GET "/api/v1/admin/incidents/$INCIDENT_ID/documents"
check_status "list PDF versions" 200
check_json "both PDF versions listed" '[.data[].version] | sort' '[1,2]'

PDF_STATUS="$(curl -sS -o "$WORKDIR/document.pdf" -w '%{http_code}' \
  "$API_BASE/api/v1/admin/documents/$DOC2_ID/download" \
  -H "Origin: $ORIGIN" -b "$JAR" -c "$JAR")"
if [ "$PDF_STATUS" = "200" ] && [ "$(head -c 5 "$WORKDIR/document.pdf")" = "%PDF-" ]; then
  pass_msg "download latest PDF returns a PDF file"
else
  fail_msg "download latest PDF: HTTP $PDF_STATUS, header '$(head -c 5 "$WORKDIR/document.pdf")'"
fi

refresh_csrf
# The guard already has one active device; the API allows only one per
# account, so revoke that device instead of registering a second one.
REVOKE_DEVICE_ID="$GUARD_DEVICE_ID"

refresh_csrf
request DELETE "/api/v1/admin/devices/$REVOKE_DEVICE_ID" '{}'
check_status "device revoke requires reason" 422

refresh_csrf
request DELETE "/api/v1/admin/devices/$REVOKE_DEVICE_ID" '{"reason":"Perangkat E2E hilang."}'
check_status "device revoke with reason" 200

refresh_csrf
request GET "/api/v1/admin/devices?status=revoked"
check_status "revoked devices can be filtered" 200
check_json "revoked device is listed" '[.data[]? | select(.id == "'"$REVOKE_DEVICE_ID"'")] | length' 1

# --- Logout ---------------------------------------------------------------
refresh_csrf
request POST /api/v1/auth/logout '{}'
check_status "logout" 200

refresh_csrf
request GET /api/v1/admin/guards
check_status "admin access after logout rejected" 401

say ""
say "Result: $PASS passed, $FAIL failed"
[ "$FAIL" -eq 0 ]
