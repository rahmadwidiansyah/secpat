#!/usr/bin/env bash
# Uptime probe for SecPat. Exit 0 when every endpoint answers, 1 otherwise.
# Usage: API_BASE=http://127.0.0.1:8000 DASHBOARD_BASE=http://127.0.0.1:5173 ./probes.sh
set -euo pipefail

API_BASE="${API_BASE:-http://127.0.0.1:8000}"
DASHBOARD_BASE="${DASHBOARD_BASE:-http://127.0.0.1:5173}"
TIMEOUT="${TIMEOUT:-5}"

failed=0

check() {
  local name="$1" url="$2" expected="$3" code
  code="$(curl -sS -o /dev/null -w '%{http_code}' --max-time "$TIMEOUT" "$url" 2>/dev/null || true)"
  if [ "$code" = "$expected" ]; then
    printf 'OK   %-14s %s\n' "$name" "$url"
  else
    printf 'FAIL %-14s %s (HTTP %s, expected %s)\n' "$name" "$url" "$code" "$expected"
    failed=1
  fi
}

check api-liveness "$API_BASE/up" 200
check api-readiness "$API_BASE/api/v1/health" 200
check dashboard "$DASHBOARD_BASE/" 200

exit "$failed"
