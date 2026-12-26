#!/bin/bash
# Sourced by tool/testflight_distribute.sh and tool/targets/ios.sh (after
# tool/common.sh and tool/store_config.sh): calls to the App Store Connect
# API, signed with the key of tool/store_config.sh's asc_credentials
# (ASC_API_KEY_ID, ASC_API_ISSUER_ID, ASC_PRIVATE_KEYS_DIR). Call
# asc_require_credentials, then asc_login, once before the other calls.

# shellcheck disable=SC2034 # used by the scripts that source this file.
{
ASC_API="https://api.appstoreconnect.apple.com/v1"
ASC_APPS="https://appstoreconnect.apple.com/apps"
# Apple caps an API token's life at 20 minutes.
ASC_TOKEN_SECONDS=1200
# A fresh token is signed once the current one has less than this left.
ASC_TOKEN_MARGIN_SECONDS=120
ASC_PAGE_SIZE=200
}

# Fails unless this Mac can call App Store Connect: the tools, and
# asc_credentials's key id, issuer id and .p8 key.
asc_require_credentials() {
	require_tools curl jq openssl xxd
	asc_credentials
	[ -n "$ASC_API_KEY_ID" ] \
		|| fail "No single key in $ASC_PRIVATE_KEYS_DIR; set ASC_API_KEY_ID. See store/PUBLISH.md."
	[ -n "$ASC_API_ISSUER_ID" ] \
		|| fail "No issuer id in $ASC_ISSUER_ID_FILE; see store/PUBLISH.md."
	[ -f "$ASC_PRIVATE_KEYS_DIR/AuthKey_$ASC_API_KEY_ID.p8" ] \
		|| fail "$ASC_PRIVATE_KEYS_DIR/AuthKey_$ASC_API_KEY_ID.p8 is missing; see store/PUBLISH.md."
}

# Base64url without padding, as JWTs want it.
b64url() { openssl base64 -A | tr '+/' '-_' | tr -d '='; }

# A short-lived App Store Connect API token (an ES256 JWT) signed with the
# .p8 key. openssl signs in DER; a JWT wants the raw 64-byte r||s, so the two
# integers are pulled out of the DER and each left-padded to 32 bytes.
asc_token() {
	local key="$ASC_PRIVATE_KEYS_DIR/AuthKey_$ASC_API_KEY_ID.p8"
	local now header payload signature
	now=$(date +%s)
	header=$(printf '{"alg":"ES256","kid":"%s","typ":"JWT"}' "$ASC_API_KEY_ID" | b64url)
	payload=$(printf '{"iss":"%s","iat":%d,"exp":%d,"aud":"appstoreconnect-v1"}' \
		"$ASC_API_ISSUER_ID" "$now" "$((now + ASC_TOKEN_SECONDS))" | b64url)
	signature=$(printf '%s.%s' "$header" "$payload" \
		| openssl dgst -sha256 -sign "$key" \
		| openssl asn1parse -inform DER \
		| awk -F: '/INTEGER/ { print $NF }' \
		| while read -r hex; do printf '%064s' "$hex" | tr ' ' 0; done \
		| xxd -r -p | b64url)
	printf '%s.%s.%s' "$header" "$payload" "$signature"
}

# Signs ASC_TOKEN, and signs it again whenever it nears expiry, so long
# waits (a build processing) outlive one token.
asc_login() {
	local now
	now=$(date +%s)
	if [ -z "${ASC_TOKEN:-}" ] \
		|| [ "$now" -ge "$((ASC_TOKEN_SIGNED_AT + ASC_TOKEN_SECONDS - ASC_TOKEN_MARGIN_SECONDS))" ]; then
		ASC_TOKEN=$(asc_token)
		ASC_TOKEN_SIGNED_AT=$now
	fi
}

# Prints App Store Connect's error detail for response $1 on stderr.
asc_error() {
	echo "App Store Connect: $(jq -r '.errors[0].detail // .' <<< "$1" 2> /dev/null || echo "$1")" >&2
}

# GETs an App Store Connect URL and prints the response, following
# `links.next` so every page's `data` is merged into one array. A single
# resource, which has no pages, is printed as its `data`, or nothing when
# there is none (`"data": null`), so `[ -n ... ]` reads it as missing.
asc_get() {
	local url="$1" response all='[]'
	asc_login
	while [ -n "$url" ]; do
		if ! response=$(curl --fail-with-body --silent --show-error \
			-H "Authorization: Bearer $ASC_TOKEN" "$url"); then
			asc_error "$response"
			return 1
		fi
		# A single resource (a build's beta detail) has no pages: its data, if any.
		all=$(jq -c --argjson all "$all" \
			'if (.data | type) == "array" then $all + .data else (.data // empty) end' <<< "$response")
		url=$(jq -r '.links.next // empty' <<< "$response")
	done
	echo "$all"
}

# Prints the App Store Connect app of bundle id PACKAGE_NAME, or nothing
# when there is none.
asc_app() {
	asc_get "$ASC_API/apps?filter%5BbundleId%5D=$PACKAGE_NAME" | jq -c '.[0] // empty'
}

# Sends JSON body $3 to API path $2 (after /v1) with method $1 (POST or
# PATCH) and prints the response. Fails on an error, except a 409 conflict
# when $4 is "ok-if-done" (the change was already made).
asc_send() {
	local method="$1" path="$2" body="$3" tolerate="${4:-}" response status
	asc_login
	response=$(curl --silent --show-error -X "$method" \
		-H "Authorization: Bearer $ASC_TOKEN" -H "Content-Type: application/json" \
		-w '\n%{http_code}' --data "$body" "$ASC_API/$path")
	status=$(tail -n 1 <<< "$response")
	response=$(sed '$d' <<< "$response")
	if [ "$status" -ge 300 ]; then
		[ "$status" = 409 ] && [ "$tolerate" = "ok-if-done" ] && return 0
		asc_error "$response"
		return 1
	fi
	echo "$response"
}
