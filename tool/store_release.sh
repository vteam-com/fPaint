#!/bin/bash

# =============================================================================
# fPaint - Store release
# =============================================================================
# Releases one build of the fPaint app to testers: a Google Play testing
# track (Closed testing by default) and TestFlight, both built and uploaded
# from this Mac.
#
# Every store release bumps the build number and keeps the version name
# (2.4.0+9 → 2.4.0+10), verifies the code once (tool/check.sh), builds every
# store's app, then commits and tags v<version>+<build>, pushes both, and
# uploads the builds of that same commit. The version name changes with
# tool/release.sh, which publishes the package and the desktop builds; a store
# release leaves pub.dev, the changelog and GitHub Releases alone.
#
# Nothing is committed until everything has been checked and built, so a
# failure before the push spends no build number.
#
# Usage: tool/store_release.sh [--only android|ios]
#   --only    Comma-separated subset of: android,ios.
#
# Env:   WHAT_TO_TEST    TestFlight's "What to Test" for this build.
#        PLAY_TRACK, PLAY_RELEASE_STATUS, PLAY_SERVICE_ACCOUNT,
#        PLAY_GCLOUD_ACCOUNT, ASC_API_KEY_ID, ASC_API_ISSUER_ID,
#        FPAINT_UPLOAD_KEYSTORE_PASSWORD
#
# See store/PUBLISH.md for the one-time setup.
# =============================================================================

# Exit on errors, unset variables, and failed pipeline commands.
set -euo pipefail

# Run from the repository root, wherever the script is called from.
cd "$(dirname "$0")/.."

# Defines the colors, fail, require_tools, the version helpers,
# RELEASE_BRANCH, REMOTE, PUBSPEC and the release-file helpers.
# shellcheck source=release_lib.sh
. tool/release_lib.sh

# The targets, in the order they are built and shipped. Each has the
# target_* functions of tool/targets/<target>.sh.
TARGETS=(android ios)

# Defines PACKAGE_NAME, APPLE_TEAM_ID, PLAY_TRACK, PLAY_API, the PLAY_*
# accounts and ASC_PRIVATE_KEYS_DIR (from tool/publish.conf), play and
# asc_credentials.
# shellcheck source=store_config.sh
. tool/store_config.sh
# shellcheck source=play_auth.sh
. tool/play_auth.sh
for target in "${TARGETS[@]}"; do
	# shellcheck source=/dev/null
	. "tool/targets/$target.sh"
done

usage() {
	echo "Usage: $0 [--only $(
		IFS=','
		echo "${TARGETS[*]}"
	)]"
	exit 1
}

# Whether $1 is one of the remaining arguments.
contains() {
	local item="$1"
	shift
	[[ " $* " == *" $item "* ]]
}

# The labels of [targets...], comma-separated.
labels_of() {
	local target labels=()
	for target in "$@"; do labels+=("$(target_label_"$target")"); done
	printf '%s, ' "${labels[@]}" | sed 's/, $//'
}

# --- Which targets -----------------------------------------------------------
ONLY=""
while [ "$#" -gt 0 ]; do
	case "$1" in
		--only)
			[ "$#" -ge 2 ] || usage
			ONLY="$2"
			shift
			;;
		*) usage ;;
	esac
	shift
done

if [ -n "$ONLY" ]; then
	IFS=',' read -r -a WANTED <<<"$ONLY"
else
	WANTED=("${TARGETS[@]}")
fi
for target in "${WANTED[@]}"; do
	contains "$target" "${TARGETS[@]}" || usage
done
# In rollout order, whatever order --only named them.
RELEASE_TARGETS=()
for target in "${TARGETS[@]}"; do
	contains "$target" "${WANTED[@]}" && RELEASE_TARGETS+=("$target")
done

# --- Version -----------------------------------------------------------------
# The build number must grow because both stores refuse one they have seen.
# The name stays: TestFlight fully reviews only the first build of a version
# name for external testers, so later builds of that name reach them sooner.
FULL_VERSION=$(read_version <"$PUBSPEC")
VERSION_NAME=$(version_name "$FULL_VERSION")
BUILD_NUMBER=$(build_number "$FULL_VERSION")
NEW_VERSION="${VERSION_NAME}+$((${BUILD_NUMBER:-0} + 1))"
PUBLISH_TAG="v${NEW_VERSION}"

echo -e "${BLUE}🏷️  Releasing fPaint ${PUBLISH_TAG} to the stores...${NC}"
echo -e "${BLUE}================================================================${NC}"

# --- Repository checks -------------------------------------------------------
# A release is exactly origin/main plus the bump, so every store gets the
# code that was reviewed and nothing that only exists on this machine.
echo -e "${YELLOW}📋 Checking the repository...${NC}"
[ -z "$(git status --porcelain)" ] || fail "The working tree has uncommitted changes; commit or stash them first."
git fetch --quiet --tags "$REMOTE" "$RELEASE_BRANCH"
CURRENT_BRANCH=$(git rev-parse --abbrev-ref HEAD)
[ "$CURRENT_BRANCH" = "$RELEASE_BRANCH" ] || fail "Release from $RELEASE_BRANCH; you are on $CURRENT_BRANCH."
[ "$(git rev-parse HEAD)" = "$(git rev-parse "$REMOTE/$RELEASE_BRANCH")" ] ||
	fail "Local $RELEASE_BRANCH differs from $REMOTE/$RELEASE_BRANCH; push or pull first."
if git rev-parse --quiet --verify "refs/tags/$PUBLISH_TAG" >/dev/null; then
	fail "Tag $PUBLISH_TAG already exists."
fi
echo -e "${GREEN}✅ $RELEASE_BRANCH is clean and matches $REMOTE${NC}"

# --- Credentials -------------------------------------------------------------
# Checked before anything changes, so a missing one costs nothing.
echo -e "${YELLOW}🔑 Checking credentials...${NC}"
require_tools flutter dart curl git jq
for target in "${RELEASE_TARGETS[@]}"; do target_check_"$target"; done

# --- Confirm -----------------------------------------------------------------
echo ""
echo -e "This will bump ${YELLOW}${FULL_VERSION}${NC} → ${YELLOW}${NEW_VERSION}${NC}, commit and tag it ${YELLOW}${PUBLISH_TAG}${NC}, and push both to ${REMOTE}."
echo -e "This Mac builds and ships, in order: $(labels_of "${RELEASE_TARGETS[@]}")."
read -r -p "Release ${PUBLISH_TAG}? [y/N] " CONFIRM
[ "$CONFIRM" = "y" ] || [ "$CONFIRM" = "Y" ] || fail "Release cancelled; nothing was changed."

# --- Bump and verify ---------------------------------------------------------
# Until the commit, any failure puts the release files back as they were.
trap restore_release_files EXIT
write_version "$PUBSPEC" "$NEW_VERSION"

# The locked packages, then format, analyze, a strict fcheck and the tests.
# tool/check.sh also writes the new version into lib/models/version.dart.
echo -e "${YELLOW}🧪 Verifying (tool/check.sh)...${NC}"
flutter pub get --enforce-lockfile >/dev/null
./tool/check.sh || fail "Verification failed; nothing was committed."
# shellcheck disable=SC2119 # nothing beyond pubspec.yaml and the generated files.
UNEXPECTED=$(unexpected_changes)
[ -z "$UNEXPECTED" ] ||
	fail "Verifying changed files it should only read; nothing was committed:
$UNEXPECTED"

# --- Build -------------------------------------------------------------------
# Every build before anything ships: a broken one costs no build number.
for target in "${RELEASE_TARGETS[@]}"; do target_build_"$target"; done

# --- Commit, tag, push -------------------------------------------------------
# Pushed before the stores see the builds: once a store has seen a build
# number it is spent, so main must already record it, or the next release
# would reuse it. The tag carries the build number, so it doesn't start the
# Release workflow, which tool/release.sh's vX.Y.Z tags do.
# shellcheck disable=SC2119 # nothing beyond pubspec.yaml and the generated files.
stage_release_files
git commit --quiet -m "$(release_commit_message "$PUBLISH_TAG")"
trap - EXIT
git tag -a "$PUBLISH_TAG" -m "fPaint ${NEW_VERSION}"

# --atomic: the commit and the tag land together or not at all.
if ! git push --atomic "$REMOTE" "$RELEASE_BRANCH" "$PUBLISH_TAG"; then
	git tag -d "$PUBLISH_TAG" >/dev/null
	git reset --quiet --hard HEAD~1
	fail "Push rejected ($REMOTE/$RELEASE_BRANCH may have moved). The local commit and tag were removed and nothing was uploaded."
fi

# --- Ship --------------------------------------------------------------------
# Each store is attempted even if the other fails.
SHIPPED=()
FAILED=()
for target in "${RELEASE_TARGETS[@]}"; do
	if target_ship_"$target"; then
		SHIPPED+=("$target")
	else
		FAILED+=("$target")
	fi
done

# --- Summary -----------------------------------------------------------------
echo -e "${BLUE}================================================================${NC}"
if [ "${#SHIPPED[@]}" -gt 0 ]; then
	echo -e "${GREEN}🎉 ${PUBLISH_TAG} shipped to: $(labels_of "${SHIPPED[@]}").${NC}"
	for target in "${SHIPPED[@]}"; do
		echo -e "${GREEN}   $(target_note_"$target")${NC}"
	done
fi
if [ "${#FAILED[@]}" -gt 0 ]; then
	for target in "${FAILED[@]}"; do
		echo -e "${RED}❌ $(target_label_"$target") failed. Fix the cause, then run: ./tool/store_release.sh --only $target (a new build number, as this one is spent)${NC}"
	done
	echo -e "${BLUE}================================================================${NC}"
	exit 1
fi
echo -e "${BLUE}================================================================${NC}"
