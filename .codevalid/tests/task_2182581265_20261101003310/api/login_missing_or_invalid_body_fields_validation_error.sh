#!/usr/bin/env bash
set -euo pipefail
source "${CODEVALID_ROOT:-.}/.codevalid/lib/cv.sh"
BASE_URL="${BASE_URL:-http://app:6713}"
cv_suffix() { printf '%s%s' "$(date +%s%N)" "$RANDOM"; }

# Given
cv_step Given "a registered user and a set of invalid login bodies" $LINENO
EMAIL="cv_loginval_$(cv_suffix)@example.test"
PASSWORD="Valid-$(cv_suffix)"
cv_http POST /auth/register "$(jq -nc --arg e "$EMAIL" --arg p "$PASSWORD" '{email:$e,password:$p,name:"CV Val"}')"
[ "$CV_HTTP_STATUS" = "201" ] || cv_fail "register expected 201 got $CV_HTTP_STATUS" $LINENO
BODIES=(
  "$(jq -nc --arg p "$PASSWORD" '{password:$p}')"
  "$(jq -nc --arg e "$EMAIL" '{email:$e}')"
  '{}'
  "$(jq -nc --arg p "$PASSWORD" '{email:"",password:$p}')"
  "$(jq -nc --arg e "$EMAIL" '{email:$e,password:""}')"
  "$(jq -nc --arg p "$PASSWORD" '{email:"not-an-email",password:$p}')"
)
LABELS=("missing email" "missing password" "empty object" "empty email" "empty password" "malformed email")

# When
cv_step When "POST /auth/login with each invalid body" $LINENO
STATUSES=(); RESP=()
for i in "${!BODIES[@]}"; do
  cv_http POST /auth/login "${BODIES[$i]}"
  STATUSES+=("$CV_HTTP_STATUS"); RESP+=("$CV_HTTP_BODY")
done

# Then
cv_step Then "each is rejected with 400 validation error and no token" $LINENO
for i in "${!BODIES[@]}"; do
  [ "${STATUSES[$i]}" = "400" ] || cv_fail "${LABELS[$i]}: expected 400 got ${STATUSES[$i]}" $LINENO
  TOK=$(printf '%s' "${RESP[$i]}" | jq -r '.token // empty' 2>/dev/null || true)
  [ -z "$TOK" ] || cv_fail "${LABELS[$i]}: expected no token got one" $LINENO
  ERR=$(printf '%s' "${RESP[$i]}" | jq -r '.error // empty' 2>/dev/null || true)
  [ -n "$ERR" ] || cv_fail "${LABELS[$i]}: expected an error message in body got ${RESP[$i]}" $LINENO
done

# Cleanup
cv_step Cleanup "nothing to remove (in-memory store, no delete endpoint)" $LINENO
echo "CODEVALID_TEST_ASSERTION_OK:login_missing_or_invalid_body_fields_validation_error"
