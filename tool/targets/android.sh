#!/bin/bash
# Sourced by tool/store_release.sh: a Google Play testing track. Uses the
# settings of tool/store_config.sh and the token of tool/play_auth.sh.

AAB_FILE="build/app/outputs/bundle/release/app-release.aab"
KEY_PROPERTIES="android/key.properties"
# Overridable from the environment: draft until Google has reviewed a first
# release (store/PUBLISH.md, Google Play step 4).
PLAY_RELEASE_STATUS="${PLAY_RELEASE_STATUS:-completed}"

# Proves the service account may release to PLAY_TRACK without publishing
# anything: opens a Play edit, rewrites the track with its current release,
# validates the edit, then deletes it. Play refuses the open when the account
# isn't invited to the app, and the validate when it may not change the track.
# On failure, play prints Google's reason. $1 is the access token.
check_play_access() {
	# play reads PLAY_ACCESS_TOKEN; local keeps this one to the check.
	# shellcheck disable=SC2034
	local PLAY_ACCESS_TOKEN="$1" edit_id status=0
	edit_id=$(play -X POST --data '' "$PLAY_API/edits" | jq -er .id) || return 1
	play "$PLAY_API/edits/$edit_id/tracks/$PLAY_TRACK" |
		play -X PUT -H "Content-Type: application/json" \
			--data-binary @- "$PLAY_API/edits/$edit_id/tracks/$PLAY_TRACK" >/dev/null &&
		play -X POST --data '' "$PLAY_API/edits/$edit_id:validate" >/dev/null ||
		status=1
	play -X DELETE "$PLAY_API/edits/$edit_id" >/dev/null 2>&1 || true
	return "$status"
}

# Fails unless the upload keystore that android/key.properties names exists
# and its password can be read (the environment, else the Keychain), as
# android/app/build.gradle reads them, so a missing key is caught before the
# version is bumped.
check_upload_key() {
	local store_file service
	store_file=$(sed -n 's/^storeFile=//p' "$KEY_PROPERTIES")
	service=$(sed -n 's/^keychainService=//p' "$KEY_PROPERTIES")
	[ -f "$store_file" ] ||
		fail "No upload keystore at '$store_file'; make it as in 'Android upload key' in store/PUBLISH.md."
	[ -n "${FPAINT_UPLOAD_KEYSTORE_PASSWORD:-}" ] && return 0
	if [ -z "$service" ] || ! security find-generic-password -s "$service" >/dev/null 2>&1; then
		fail "No Keychain item '$service' for the upload keystore's password; see 'Android upload key' in store/PUBLISH.md."
	fi
}

target_label_android() { echo "Google Play ($PLAY_TRACK track)"; }

# Fails unless this Mac can build and upload to Google Play.
target_check_android() {
	require_tool gcloud "see store/PUBLISH.md"
	[ -n "$PLAY_SERVICE_ACCOUNT" ] && [[ "$PLAY_SERVICE_ACCOUNT" != *"<"* ]] ||
		fail "No Play service account: set PLAY_SERVICE_ACCOUNT_DEFAULT in tool/publish.local.conf (copy publish.local.conf.example); see Google Play step 3 in store/PUBLISH.md."
	[ -f "$KEY_PROPERTIES" ] || fail "$KEY_PROPERTIES is missing; see 'Android upload key' in store/PUBLISH.md."
	check_upload_key
	PLAY_GCLOUD_ACCOUNT="${PLAY_GCLOUD_ACCOUNT:-$(gcloud config get-value account 2>/dev/null)}"
	[ -n "$PLAY_GCLOUD_ACCOUNT" ] ||
		fail "gcloud has no active account; run 'gcloud auth login', or set PLAY_GCLOUD_ACCOUNT."
	local token
	token=$(play_access_token) ||
		fail "$PLAY_GCLOUD_ACCOUNT can't get a Google Play token for $PLAY_SERVICE_ACCOUNT. Set PLAY_GCLOUD_ACCOUNT to the account granted in Google Play step 3 of store/PUBLISH.md, or run that step."
	check_play_access "$token" ||
		fail "$PLAY_SERVICE_ACCOUNT can't release $PACKAGE_NAME to $PLAY_TRACK; see Google Play steps 1 to 3 in store/PUBLISH.md."
	echo -e "${GREEN}✅ Google Play: $PLAY_GCLOUD_ACCOUNT as $PLAY_SERVICE_ACCOUNT → track $PLAY_TRACK ($PLAY_RELEASE_STATUS)${NC}"
}

target_build_android() {
	echo -e "${YELLOW}🤖 Building the Android app bundle...${NC}"
	flutter build appbundle --release
}

# Uploads the bundle; fails (without exiting) when Play refuses it.
target_ship_android() {
	echo -e "${YELLOW}📤 Uploading to Google Play...${NC}"
	PLAY_ACCESS_TOKEN=$(play_access_token) \
		PLAY_PACKAGE_NAME="$PACKAGE_NAME" PLAY_TRACK="$PLAY_TRACK" PLAY_RELEASE_STATUS="$PLAY_RELEASE_STATUS" \
		tool/play_upload.sh "$AAB_FILE"
}

target_note_android() {
	if [ "$PLAY_RELEASE_STATUS" = draft ]; then
		echo "Google Play: a draft on $PLAY_TRACK; roll it out in Play Console."
	else
		echo "Google Play: testers on $PLAY_TRACK get it once Google's review of the release passes."
	fi
}
