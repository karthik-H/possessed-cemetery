#!/usr/bin/env bash
set -euo pipefail
source "${CODEVALID_ROOT:-.}/.codevalid/lib/cv.sh"
BASE_URL="${BASE_URL:-http://app:6713}"
cv_suffix() { printf '%s%s' "$(date +%s%N)" "$RANDOM"; }

# Given
cv_step Given "a new unique email, a 100-char name (max) and an 8-char password (min)" $LINENO
SUF=$(cv_suffix)
EMAIL="cv_boundary_${SUF}@example.test"
PASSWORD="Ab1!xyz9"
[ ${#PASSWORD} -eq 8 ] || cv_fail "test setup: password must be 8 chars" $LINENO
LONG_NAME=$(printf 'N%.0s' $(seq 1 100))
[ ${#LONG_NAME} -eq 100 ] || cv_fail "test setup: name must be 100 chars" $LINENO
BODY=$(jq -nc --arg e "$EMAIL" --arg p "$PASSWORD" --arg n "$LONG_NAME" '{email:$e,password:$p,name:$n}')

# When
cv_step When "registering with boundary-but-valid values" $LINENO
cv_http POST /auth/register "$BODY"

# Then
cv_step Then "the account is created with the full name and the credentials log in" $LINENO
[ "$CV_HTTP_STATUS" = "201" ] || cv_fail "expected 201 got $CV_HTTP_STATUS: $CV_HTTP_BODY" $LINENO
GOT_NAME=$(printf '%s' "$CV_HTTP_BODY" | jq -r '.user.name // empty')
[ "$GOT_NAME" = "$LONG_NAME" ] || cv_fail "expected user.name to be the full 100-char name got '${GOT_NAME}'" $LINENO
GOT_EMAIL=$(printf '%s' "$CV_HTTP_BODY" | jq -r '.user.email // empty')
[ "$GOT_EMAIL" = "$EMAIL" ] || cv_fail "expected user.email $EMAIL got $GOT_EMAIL" $LINENO
TOKEN=$(printf '%s' "$CV_HTTP_BODY" | jq -r '.token // empty')
[ -n "$TOKEN" ] || cv_fail "expected token in register response" $LINENO
if printf '%s' "$CV_HTTP_BODY" | jq -e '.user | has("password") or has("passwordHash")' >/dev/null; then
  cv_fail "expected no password fields in user object" $LINENO
fi
cv_http POST /auth/login "$(jq -nc --arg e "$EMAIL" --arg p "$PASSWORD" '{email:$e,password:$p}')"
[ "$CV_HTTP_STATUS" = "200" ] || cv_fail "expected login with min-length password 200 got $CV_HTTP_STATUS" $LINENO
[ -n "$(printf '%s' "$CV_HTTP_BODY" | jq -r '.token // empty')" ] || cv_fail "expected token on login" $LINENO
[ "$(printf '%s' "$CV_HTTP_BODY" | jq -r '.user.name // empty')" = "$LONG_NAME" ] || cv_fail "expected login user.name to be the 100-char name" $LINENO

# Cleanup
cv_step Cleanup "nothing to remove (in-memory store, no delete endpoint)" $LINENO
echo "CODEVALID_TEST_ASSERTION_OK:registration_with_boundary_values"
