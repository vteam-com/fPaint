#!/bin/bash

# =============================================================================
# fPaint - TestFlight distribution
# =============================================================================
# Hands the build of pubspec.yaml's version to testers once App Store Connect
# has processed it, which otherwise takes clicks on the website:
#   1. waits for Apple to finish processing the upload (5–30 min);
#   2. fills in "What to Test" with WHAT_TO_TEST_DEFAULT, or $WHAT_TO_TEST;
#   3. turns on emailing testers when the build becomes available to them;
#   4. adds the build to every beta group that does not already get every
#      build automatically;
#   5. submits it to Beta App Review when one of those groups is external.
#      Apple then releases it to external testers once review passes, often
#      at once for a version it has already approved.
# Every step can run twice, so a failed run can simply be repeated.
#
# Used by tool/release.sh after the upload.
# Authenticates like tool/testflight_upload.sh.
#
# Usage: tool/testflight_distribute.sh
# Env:   ASC_API_KEY_ID, ASC_API_ISSUER_ID (default: as tool/release.sh finds
#        them), WHAT_TO_TEST (optional)
# =============================================================================

# Exit on errors, unset variables, and failed pipeline commands.
set -euo pipefail

cd "$(dirname "$0")/.."

# shellcheck source=common.sh
. tool/common.sh
# shellcheck source=version_lib.sh
. tool/version_lib.sh
# Defines PACKAGE_NAME, ASC_PRIVATE_KEYS_DIR and asc_credentials.
# shellcheck source=store_config.sh
. tool/store_config.sh
# shellcheck source=asc_api.sh
. tool/asc_api.sh

# How long to wait for Apple to process the build, and how often to look.
PROCESSING_TIMEOUT_SECONDS=3600
POLL_SECONDS=30
# What testers read with every build; $WHAT_TO_TEST overrides it.
WHAT_TO_TEST_DEFAULT="Fixes and improvements. Please send us your feedback and comments!"

asc_require_credentials

FULL_VERSION=$(read_version < pubspec.yaml)
VERSION_NAME=$(version_name "$FULL_VERSION")
BUILD_NUMBER=$(build_number "$FULL_VERSION")
[ -n "$BUILD_NUMBER" ] || fail "pubspec.yaml's version $FULL_VERSION has no build number."

asc_login
APP=$(asc_app)
APP_ID=$(jq -r '.id // empty' <<< "${APP:-null}")
[ -n "$APP_ID" ] || fail "No App Store Connect app has bundle id $PACKAGE_NAME."

# --- 1. Wait for processing ---------------------------------------------------
echo -e "${YELLOW}⏳ Waiting for App Store Connect to process $FULL_VERSION...${NC}"
deadline=$(($(date +%s) + PROCESSING_TIMEOUT_SECONDS))
while :; do
	asc_login
	build=$(asc_get "$ASC_API/builds?filter%5Bapp%5D=$APP_ID&filter%5Bversion%5D=$BUILD_NUMBER&filter%5BpreReleaseVersion.version%5D=$VERSION_NAME" \
		| jq -c '.[0] // empty')
	state=""
	[ -z "$build" ] || state=$(jq -r '.attributes.processingState // empty' <<< "$build")
	case "$state" in
		VALID) break ;;
		FAILED | INVALID) fail "App Store Connect could not process build $FULL_VERSION ($state)." ;;
	esac
	[ "$(date +%s)" -lt "$deadline" ] \
		|| fail "Build $FULL_VERSION is still ${state:-not listed} after $((PROCESSING_TIMEOUT_SECONDS / 60)) min. Run tool/testflight_distribute.sh again later."
	sleep "$POLL_SECONDS"
done
BUILD_ID=$(jq -r '.id' <<< "$build")
echo -e "${GREEN}✅ Processed${NC}"

# --- 2. What to Test ----------------------------------------------------------
NOTES="${WHAT_TO_TEST:-$WHAT_TO_TEST_DEFAULT}"
localizations=$(asc_get "$ASC_API/builds/$BUILD_ID/betaBuildLocalizations")
if [ "$(jq length <<< "$localizations")" -eq 0 ]; then
	locale=$(jq -r '.attributes.primaryLocale // "en-US"' <<< "$APP")
	asc_send POST betaBuildLocalizations "$(jq -n --arg locale "$locale" --arg notes "$NOTES" --arg build "$BUILD_ID" \
		'{data: {type: "betaBuildLocalizations", attributes: {locale: $locale, whatsNew: $notes},
		  relationships: {build: {data: {type: "builds", id: $build}}}}}')" > /dev/null
else
	for id in $(jq -r '.[].id' <<< "$localizations"); do
		asc_send PATCH "betaBuildLocalizations/$id" "$(jq -n --arg id "$id" --arg notes "$NOTES" \
			'{data: {type: "betaBuildLocalizations", id: $id, attributes: {whatsNew: $notes}}}')" > /dev/null
	done
fi
echo -e "${GREEN}✅ What to Test:${NC}"
echo "   $NOTES"

# --- 3. Notify testers --------------------------------------------------------
detail_id=$(asc_get "$ASC_API/builds/$BUILD_ID/buildBetaDetail" | jq -r '.id // empty')
if [ -n "$detail_id" ]; then
	asc_send PATCH "buildBetaDetails/$detail_id" "$(jq -n --arg id "$detail_id" \
		'{data: {type: "buildBetaDetails", id: $id, attributes: {autoNotifyEnabled: true}}}')" > /dev/null
fi

# --- 4. Beta groups -----------------------------------------------------------
groups=$(asc_get "$ASC_API/betaGroups?filter%5Bapp%5D=$APP_ID&limit=$ASC_PAGE_SIZE")
[ "$(jq length <<< "$groups")" -gt 0 ] \
	|| echo -e "${YELLOW}⚠️  No TestFlight group yet, so no tester gets this build: add one (Apple step 3 of store/PUBLISH.md), then run this again.${NC}"
external=0
while IFS=$'\t' read -r id name internal all_builds; do
	[ -n "$id" ] || continue
	testers=$(asc_get "$ASC_API/betaGroups/$id/betaTesters?limit=$ASC_PAGE_SIZE" | jq length)
	[ "$testers" -gt 0 ] \
		|| echo -e "${YELLOW}⚠️  $name has no testers, so no one in it is invited: add them at $ASC_APPS/$APP_ID/testflight/groups/$id${NC}"
	if [ "$internal" = true ] && [ "$all_builds" = true ]; then
		echo -e "${GREEN}✅ $name gets it automatically${NC}"
		continue
	fi
	asc_send POST "betaGroups/$id/relationships/builds" \
		"$(jq -n --arg build "$BUILD_ID" '{data: [{type: "builds", id: $build}]}')" ok-if-done > /dev/null
	echo -e "${GREEN}✅ Added to $name${NC}"
	[ "$internal" = true ] || external=1
done < <(jq -r '.[] | [.id, .attributes.name, (.attributes.isInternalGroup | tostring),
	((.attributes.hasAccessToAllBuilds // false) | tostring)] | @tsv' <<< "$groups")

# --- 5. Beta App Review -------------------------------------------------------
if [ "$external" -eq 1 ]; then
	# Asks for the review's state rather than reading a 409 as "already
	# submitted": Apple also answers 409 when it refuses a submission.
	review=$(asc_get "$ASC_API/betaAppReviewSubmissions?filter%5Bbuild%5D=$BUILD_ID" \
		| jq -r '.[0].attributes.betaReviewState // empty')
	if [ -z "$review" ]; then
		review=$(asc_send POST betaAppReviewSubmissions "$(jq -n --arg build "$BUILD_ID" \
			'{data: {type: "betaAppReviewSubmissions", relationships: {build: {data: {type: "builds", id: $build}}}}}')" \
			| jq -r '.data.attributes.betaReviewState // empty') \
			|| fail "Apple did not take $FULL_VERSION for Beta App Review (its reason is above), so external testers do not get it. Fix that (often Test Information, Apple step 4 of store/PUBLISH.md), then run tool/testflight_distribute.sh again."
	fi
	case "$review" in
		APPROVED) echo -e "${GREEN}✅ Beta App Review passed; external testers have it.${NC}" ;;
		REJECTED) fail "Beta App Review rejected $FULL_VERSION; see $ASC_APPS/$APP_ID/testflight/ios" ;;
		*) echo -e "${GREEN}✅ In Beta App Review (${review:-submitted}); external testers get it once it passes.${NC}" ;;
	esac
fi
echo -e "${GREEN}🎉 $FULL_VERSION is on its way to testers: $ASC_APPS/$APP_ID/testflight/ios${NC}"
