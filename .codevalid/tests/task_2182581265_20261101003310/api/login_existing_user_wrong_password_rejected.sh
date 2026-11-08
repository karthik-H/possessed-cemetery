#!/usr/bin/env bash
set -euo pipefail
source "${CODEVALID_ROOT:-.}/.codevalid/lib/cv.sh"
BASE_URL="${BASE_URL:-http://app:6713}"
cv_suffix() { printf '%s%s' "$(date +%s%N)" "$RANDOM"; }

# Given
cv_step Given "a registered user exists" $LINENO
EMAIL="cv_wrongpw_$(cv_suffix)@example.test"
PASSWORD="Right-$(cv_suffix)"
WRONG="Wrong-$(cv_suffix)"
cv_http POST /auth/register "$(jq -nc --arg e "$EMAIL" --arg p "$PASSWORD" '{email:$e,password:$p,name:"CV WrongPw"}')"
[ "$CV_HTTP_STATUS" = "201" ] || cv_fail "register expected 201 got $CV_HTTP_STATUS" $LINENO

# When
cv_step When "logging in with the correct email and a wrong password" $LINENO
cv_http POST /auth/login "$(jq -nc --arg e "$EMAIL" --arg p "$WRONG" '{email:$e,password:$p}')"

# Then
cv_step Then "login is rejected with 401 and no token or user is issued" $LINENO
[ "$CV_HTTP_STATUS" = "401" ] || cv_fail "expected 401 got $CV_HTTP_STATUS" $LINENO
TOK=$(printf '%s' "$CV_HTTP_BODY" | jq -r '.token // empty' 2>/dev/null || true)
[ -z "$TOK" ] || cv_fail "expected no token got one" $LINENO
USR=$(printf '%s' "$CV_HTTP_BODY" | jq -c '.user // empty' 2>/dev/null || true)
[ -z "$USR" ] || cv_fail "expected no user object got $USR" $LINENO
case "$CV_HTTP_BODY" in *"$WRONG"*|*"$PASSWORD"*) cv_fail "expected no password echoed in body" $LINENO ;; esac

# Cleanup
cv_step Cleanup "nothing to remove (in-memory store, no delete endpoint)" $LINENO
echo "CODEVALID_TEST_ASSERTION_OK:login_existing_user_wrong_password_rejected"
