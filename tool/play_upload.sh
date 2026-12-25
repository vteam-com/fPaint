#!/bin/bash

# =============================================================================
# fPaint - Google Play upload
# =============================================================================
# Uploads an Android App Bundle to a Google Play track through the Play
# Developer API, in one edit: create the edit, upload the bundle, point the
# track at the new version code, commit.
#
# Authenticates with a short-lived OAuth access token that tool/store_release.sh
# mints for the publisher service account, so no Play key is stored anywhere.
#
# Usage: tool/play_upload.sh <path/to/app-release.aab>
# Env:   PLAY_ACCESS_TOKEN, PLAY_PACKAGE_NAME, PLAY_TRACK, PLAY_RELEASE_STATUS
# =============================================================================

# Exit on errors, unset variables, and failed pipeline commands.
set -euo pipefail

AAB_FILE="${1:?Usage: $0 <path/to/app-release.aab>}"
: "${PLAY_ACCESS_TOKEN:?}" "${PLAY_PACKAGE_NAME:?}" "${PLAY_TRACK:?}" "${PLAY_RELEASE_STATUS:?}"

# Defines play_api_url and play.
# shellcheck source=play_api.sh
. "$(dirname "$0")/play_api.sh"

API="$(play_api_url "$PLAY_PACKAGE_NAME")"
UPLOAD_API="$(play_api_url "$PLAY_PACKAGE_NAME" upload)"

EDIT_ID=$(play -X POST --data '' "$API/edits" | jq -r .id)
echo "Opened edit $EDIT_ID"

VERSION_CODE=$(play -X POST \
	-H "Content-Type: application/octet-stream" \
	--data-binary "@$AAB_FILE" \
	"$UPLOAD_API/edits/$EDIT_ID/bundles?uploadType=media" | jq -r .versionCode)
echo "Uploaded version code $VERSION_CODE"

jq -n --arg track "$PLAY_TRACK" --arg code "$VERSION_CODE" --arg status "$PLAY_RELEASE_STATUS" \
	'{track: $track, releases: [{versionCodes: [$code], status: $status}]}' \
	| play -X PUT -H "Content-Type: application/json" --data-binary @- \
		"$API/edits/$EDIT_ID/tracks/$PLAY_TRACK" > /dev/null
echo "Assigned to track $PLAY_TRACK ($PLAY_RELEASE_STATUS)"

play -X POST --data '' "$API/edits/$EDIT_ID:commit" > /dev/null \
	|| { echo "Edit $EDIT_ID was not committed, so nothing reached $PLAY_TRACK; see Troubleshooting in store/PUBLISH.md." >&2; exit 1; }
echo "Committed: version code $VERSION_CODE is on $PLAY_TRACK"
