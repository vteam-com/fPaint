#!/bin/bash
# Sourced by the store scripts (release.sh, testflight_distribute.sh):
# the settings they share, read from tool/publish.conf and, for the account
# names kept out of the public repo, tool/publish.local.conf.

# shellcheck source=publish.conf
. "$(dirname "${BASH_SOURCE[0]}")/publish.conf"
# Git-ignored; see tool/publish.local.conf.example.
PUBLISH_LOCAL_CONF="$(dirname "${BASH_SOURCE[0]}")/publish.local.conf"
if [ -f "$PUBLISH_LOCAL_CONF" ]; then
	# shellcheck source=/dev/null
	. "$PUBLISH_LOCAL_CONF"
fi
# Defines play_api_url, google_error and play.
# shellcheck source=play_api.sh
. "$(dirname "${BASH_SOURCE[0]}")/play_api.sh"

# The signing team's file: git-ignored, as the repo is public (see
# ios/Flutter/Signing.xcconfig.example).
SIGNING_XCCONFIG="$(dirname "${BASH_SOURCE[0]}")/../ios/Flutter/Signing.xcconfig"

# shellcheck disable=SC2034 # used by the scripts that source this file.
{
# The Apple Developer team that signs the iOS app, as Xcode reads it; empty
# without the file, which only the iOS target needs.
APPLE_TEAM_ID="$(sed -n 's/^[[:space:]]*DEVELOPMENT_TEAM[[:space:]]*=[[:space:]]*\([A-Z0-9]*\).*/\1/p' \
	"$SIGNING_XCCONFIG" 2>/dev/null | head -1 || true)"
PLAY_TRACK="${PLAY_TRACK:-$PLAY_TRACK_DEFAULT}"
PLAY_SERVICE_ACCOUNT="${PLAY_SERVICE_ACCOUNT:-${PLAY_SERVICE_ACCOUNT_DEFAULT:-}}"
# The Google login allowed to act as PLAY_SERVICE_ACCOUNT; gcloud's active
# one when neither sets it. Resolved by the Android target, which needs gcloud.
PLAY_GCLOUD_ACCOUNT="${PLAY_GCLOUD_ACCOUNT:-${PLAY_GCLOUD_ACCOUNT_DEFAULT:-}}"
# Google Play Developer API base for this app.
PLAY_API="$(play_api_url "$PACKAGE_NAME")"
# Where App Store Connect API keys are kept (also what altool reads).
ASC_PRIVATE_KEYS_DIR="$HOME/.appstoreconnect/private_keys"
# The App Store Connect issuer id, saved beside the keys.
ASC_ISSUER_ID_FILE="$HOME/.appstoreconnect/issuer_id"
}

# Sets ASC_API_KEY_ID and ASC_API_ISSUER_ID, keeping either when the
# environment sets it: the key id from the only key in ASC_PRIVATE_KEYS_DIR,
# the issuer id from ASC_ISSUER_ID_FILE. On a terminal, a missing issuer id
# is asked for once and saved there, so later runs need nothing set.
asc_credentials() {
	ASC_API_KEY_ID="${ASC_API_KEY_ID:-}"
	ASC_API_ISSUER_ID="${ASC_API_ISSUER_ID:-}"
	if [ -z "$ASC_API_KEY_ID" ]; then
		local keys=("$ASC_PRIVATE_KEYS_DIR"/AuthKey_*.p8)
		[ "${#keys[@]}" -eq 1 ] && [ -f "${keys[0]}" ] &&
			ASC_API_KEY_ID=$(basename "${keys[0]}" .p8 | sed 's/^AuthKey_//')
	fi
	if [ -z "$ASC_API_ISSUER_ID" ] && [ -f "$ASC_ISSUER_ID_FILE" ]; then
		ASC_API_ISSUER_ID=$(tr -d '[:space:]' <"$ASC_ISSUER_ID_FILE")
	fi
	if [ -z "$ASC_API_ISSUER_ID" ] && [ -t 0 ]; then
		read -r -p "App Store Connect issuer id (Users and Access → Integrations → App Store Connect API): " ASC_API_ISSUER_ID
		if [ -n "$ASC_API_ISSUER_ID" ]; then
			mkdir -p "$(dirname "$ASC_ISSUER_ID_FILE")"
			echo "$ASC_API_ISSUER_ID" >"$ASC_ISSUER_ID_FILE"
		fi
	fi
	return 0
}
