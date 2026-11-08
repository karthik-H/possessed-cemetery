#!/usr/bin/env bash
set -euo pipefail
source "${CODEVALID_ROOT:-.}/.codevalid/lib/cv.sh"
BASE_URL="${BASE_URL:-http://app:6713}"
cv_suffix() { printf '%s%s' "$(date +%s%N)" "$RANDOM"; }

# Given
cv_step Given "an email that was never registered" $LINENO
EMAIL="cv_unknown_$(cv_suffix)@example.test"
PASSWORD="Some-$(cv_suffix)"

# When
cv_step When "logging in with the unknown email" $LINENO
cv_http POST /auth/login "$(jq -nc --arg e "$EMAIL" --arg p "$PASSWORD" '{email:$e,password:$p}')"

# Then
cv_step Then "login is rejected, no token issued, and no account was implicitly created" $LINENO
[ "$CV_HTTP_STATUS" = "401" ] || cv_fail "expected 401 got $CV_HTTP_STATUS" $LINENO
TOK=$(printf '%s' "$CV_HTTP_BODY" | jq -r '.token // empty' 2>/dev/null || true)
[ -z "$TOK" ] || cv_fail "expected no token got one" $LINENO
cv_http POST /auth/login "$(jq -nc --arg e "$EMAIL" --arg p "$PASSWORD" '{email:$e,password:$p}')"
[ "$CV_HTTP_STATUS" = "401" ] || cv_fail "expected repeat login still 401 (no implicit account) got $CV_HTTP_STATUS" $LINENO

# Cleanup
cv_step Cleanup "nothing created" $LINENO
echo "CODEVALID_TEST_ASSERTION_OK:login_unknown_user_rejected"
