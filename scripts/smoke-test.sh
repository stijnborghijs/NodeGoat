#!/usr/bin/env bash
# Smoke test: does the most important flow still work?
# 1. The login page loads.
# 2. user1 can log in and lands on the dashboard.
# Usage: bash scripts/smoke-test.sh [base-url]   (default: http://localhost:4000)
set -euo pipefail

BASE="${1:-http://localhost:4000}"
BASE="${BASE%/}"

echo "Smoke test against $BASE"

# Wait until the app answers (up to ~2 minutes, e.g. a cold start on Render).
for i in $(seq 1 60); do
    if curl -fsS -o /dev/null "$BASE/login"; then
        break
    fi
    if [ "$i" -eq 60 ]; then
        echo "FAIL: $BASE/login did not respond" >&2
        exit 1
    fi
    sleep 2
done

# 1. Login page shows the login form.
LOGIN_PAGE="$(curl -fsS "$BASE/login")"
if ! grep -q 'name="userName"' <<< "$LOGIN_PAGE"; then
    echo "FAIL: login page has no login form" >&2
    exit 1
fi
echo "OK: login page loads"

# 2. Log in as user1 and follow the redirect to the dashboard.
JAR="$(mktemp)"
trap 'rm -f "$JAR"' EXIT

RESULT="$(curl -sS -o /dev/null -w '%{http_code} %{redirect_url}' -c "$JAR" -b "$JAR" \
    --data 'userName=user1&password=User1_123' "$BASE/login")"
CODE="${RESULT%% *}"
LOCATION="${RESULT#* }"

if [ "$CODE" != "302" ] || [[ "$LOCATION" != *"/dashboard" ]]; then
    echo "FAIL: login did not redirect to /dashboard (got: $RESULT)" >&2
    exit 1
fi

DASHBOARD="$(curl -fsS -b "$JAR" "$BASE/dashboard")"
if ! grep -q 'John' <<< "$DASHBOARD"; then
    echo "FAIL: dashboard does not show the logged-in user" >&2
    exit 1
fi
echo "OK: user1 can log in and sees the dashboard"

echo "Smoke test passed"
