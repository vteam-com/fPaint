#!/bin/bash
# Sourced by tool/store_release.sh: a Google Play API token
# for the publisher service account, signed by your gcloud login. Uses
# PLAY_GCLOUD_ACCOUNT and PLAY_SERVICE_ACCOUNT (see store_config.sh).

# Defines google_error.
# shellcheck source=play_api.sh
. "$(dirname "${BASH_SOURCE[0]}")/play_api.sh"

# Mints a one-hour Google Play access token for the publisher service account.
# Your gcloud login signs the request, so it needs the Service Account Token
# Creator role on that account; no service-account key exists anywhere.
# On failure, prints Google's reason to stderr.
play_access_token() {
	local user_token response
	user_token=$(gcloud auth print-access-token "$PLAY_GCLOUD_ACCOUNT" 2> /dev/null) \
		|| { echo "gcloud has no valid login for $PLAY_GCLOUD_ACCOUNT; run 'gcloud auth login $PLAY_GCLOUD_ACCOUNT'." >&2; return 1; }
	response=$(curl --silent --show-error -X POST \
		-H "Authorization: Bearer $user_token" \
		-H "Content-Type: application/json" \
		--data '{"scope":["https://www.googleapis.com/auth/androidpublisher"]}' \
		"https://iamcredentials.googleapis.com/v1/projects/-/serviceAccounts/$PLAY_SERVICE_ACCOUNT:generateAccessToken") \
		|| return 1
	if ! jq -er .accessToken <<< "$response" 2> /dev/null; then
		echo "Google: $(google_error "$response")" >&2
		return 1
	fi
}
