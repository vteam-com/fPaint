#!/bin/bash
# Releases fPaint on every platform, with one command from this Mac.
#
# Usage: tool/release.sh <build|patch|minor|major|X.Y.Z> [--only android,ios,desktop,package]
#   build  2.1.3+7 -> 2.1.3+8  a test build, to try a fix or new UI fast
#   patch  2.1.3+7 -> 2.1.4+8  minor  -> 2.2.0+8  major  -> 3.0.0+8
#   X.Y.Z  that exact version
#   --only what to ship, all by default; a new version always ships desktop
#          and the package
#
#              build (test build)            patch, minor, major, X.Y.Z
#   iOS        TestFlight                    TestFlight
#   Android    Google Play testing track     Google Play testing track
#   Desktop    a GitHub pre-release, which   the latest GitHub Release, which
#              no installed app is offered   running apps offer as an update
#   Web        paint.vteam.com, once CI passes on the pushed commit (both)
#   pub.dev    the fpaint package            the fpaint package
#   CHANGELOG  one line per commit           one line per commit
#   Checks     tool/check.sh                 tool/check.sh
#
# Without the package (--only ios), a test build runs only flutter analyze,
# as CI tests the pushed commit, and leaves the changelog alone: the next
# published entry lists those commits.
#
# A test build keeps the version name because Apple fully reviews only the
# first build of a version name for TestFlight's external testers; later
# builds of that name usually reach them sooner. TestFlight's internal
# testers never wait for a review.
#
# Everything is checked and built before the commit, so a failure until then
# puts the files back and spends no build number. The commit and its tag
# (v2.1.3+8 for a test build, v2.1.4 for a version) are then pushed together,
# and every platform is tried even if another fails.
#
# When the package goes out, answer e at the prompt to edit the changelog
# entry in $EDITOR (vi by default), e.g. to sort lines under ### Add / Change / Fix.
#
# Env: WHAT_TO_TEST    TestFlight's "What to Test" for this build.
#      PLAY_TRACK, PLAY_RELEASE_STATUS, PLAY_SERVICE_ACCOUNT,
#      PLAY_GCLOUD_ACCOUNT, ASC_API_KEY_ID, ASC_API_ISSUER_ID,
#      FPAINT_UPLOAD_KEYSTORE_PASSWORD
#
# One-time setup of the stores: store/PUBLISH.md. pub.dev needs a login
# (dart pub login) as an uploader of fpaint; a version there can never be
# replaced or deleted. Desktop test builds need the gh CLI, logged in.

set -euo pipefail

cd "$(dirname "$0")/.."

# Defines the colors, fail, require_tools, the version helpers,
# RELEASE_BRANCH, REMOTE, PUBSPEC, RELEASE_COMMIT_PATTERN and the
# release-file helpers.
# shellcheck source=release_lib.sh
. tool/release_lib.sh
# Defines PACKAGE_NAME, APPLE_TEAM_ID, PLAY_TRACK, PLAY_API, the PLAY_*
# accounts, ASC_PRIVATE_KEYS_DIR, play and asc_credentials.
# shellcheck source=store_config.sh
. tool/store_config.sh
# shellcheck source=play_auth.sh
. tool/play_auth.sh

CHANGELOG="CHANGELOG.md"
PACKAGE="fpaint"
# Where pub.dev lists the package's published versions
PUB_PACKAGE_API="https://pub.dev/api/packages/$PACKAGE"
RELEASE_WORKFLOW="release.yml"
WORKFLOW_URL="https://github.com/vteam-com/fPaint/actions/workflows/$RELEASE_WORKFLOW"
TEST_BUILD="build"
DESKTOP="desktop"
PUB="package"
# The apps built on this Mac, in the order they are built and shipped: iOS
# last, as it waits for Apple's processing. Each has the target_* functions
# of tool/targets/<store>.sh.
ALL_STORES=(android ios)
for store in "${ALL_STORES[@]}"; do
	# shellcheck source=/dev/null
	. "tool/targets/$store.sh"
done

usage() {
	sed -n '/^# Usage:/,/^#$/s/^# \{0,1\}//p' "$0" >&2
	exit 1
}

# Escapes the Markdown of each line outside its `code` spans, so a <tag>,
# a * or a \ in a commit subject shows as written
markdown_text() {
	awk -F'`' -v OFS='`' '{ for (i = 1; i <= NF; i += 2) gsub(/[\\<*]/, "\\\\&", $i); print }'
}

# --- What to release ----------------------------------------------------
[ $# -ge 1 ] || usage
release="$1"
shift
only="android,ios,$DESKTOP,$PUB"
while [ $# -gt 0 ]; do
	[ "$1" = "--only" ] && [ $# -ge 2 ] || usage
	only="$2"
	shift 2
done
for app in ${only//,/ }; do
	case "$app" in
		android | ios | "$DESKTOP" | "$PUB") ;;
		*) usage ;;
	esac
done
wanted() { [[ ",$only," == *",$1,"* ]]; }
is_test_build() { [ "$release" = "$TEST_BUILD" ]; }

stores=()
for store in "${ALL_STORES[@]}"; do
	if wanted "$store"; then stores+=("$store"); fi
done
# The tag of a new version always starts the desktop builds
with_desktop=false
if wanted "$DESKTOP" || ! is_test_build; then with_desktop=true; fi
with_package=false
if wanted "$PUB" || ! is_test_build; then with_package=true; fi
[ "${#stores[@]}" -gt 0 ] || "$with_desktop" || "$with_package" || usage

# --- The new version ----------------------------------------------------
current="$(read_version <"$PUBSPEC")"
[ -n "$current" ] || fail "no version in $PUBSPEC"
current_name="$(version_name "$current")"
current_build="$(build_number "$current")"
IFS=. read -r major minor patch <<<"$current_name"

case "$release" in
	"$TEST_BUILD") version="$current_name" ;;
	major) version="$((major + 1)).0.0" ;;
	minor) version="$major.$((minor + 1)).0" ;;
	patch) version="$major.$minor.$((patch + 1))" ;;
	*)
		[[ "$release" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] || usage
		version="$release"
		;;
esac
# Both stores refuse a build number they have seen, so it always grows
full_version="$version+$((${current_build:-0} + 1))"
# The Release workflow starts by itself only for a tag without a build number
if is_test_build; then tag="v$full_version"; else tag="v$version"; fi

# --- The repository is ready ----------------------------------------------
[ "$(git branch --show-current)" = "$RELEASE_BRANCH" ] ||
	fail "releases are made from $RELEASE_BRANCH"
[ -z "$(git status --porcelain)" ] ||
	fail "commit or stash your changes first"
[ -f "$CHANGELOG" ] || fail "no $CHANGELOG"
git fetch --quiet --tags "$REMOTE" "$RELEASE_BRANCH"
# Commits not pushed yet go out with the release; commits only on the remote
# would get the push at the end rejected, after the long checks
git merge-base --is-ancestor "$REMOTE/$RELEASE_BRANCH" HEAD ||
	fail "$REMOTE/$RELEASE_BRANCH has commits $RELEASE_BRANCH lacks: pull first"

# The remote holds the releases: a tag found only here was never pushed, so
# it is left over from an earlier try and the release moves it
[ -z "$(git ls-remote --tags "$REMOTE" "refs/tags/$tag")" ] ||
	fail "$tag is already released on $REMOTE"
stale_tag="$(git log -1 --format='%h %s' "refs/tags/$tag" 2>/dev/null || true)"

# --- Every destination is ready ----------------------------------------------
# Checked before anything changes, so a missing credential costs nothing
require_tools flutter dart curl git jq
for store in ${stores[@]+"${stores[@]}"}; do "target_check_$store"; done
if is_test_build && "$with_desktop"; then
	require_tool gh "brew install gh"
	gh auth status >/dev/null 2>&1 || fail "gh is not logged in: run gh auth login"
fi

# Fails unless pub.dev would take this version of the package
check_package() {
	local pub_response pub_status report
	# A 404 means the package was never published; any other failure stops
	pub_response="$(curl -s -w '\n%{http_code}' "$PUB_PACKAGE_API" || true)"
	pub_status="${pub_response##*$'\n'}"
	case "$pub_status" in
		200)
			! grep -q "\"version\":\"$full_version\"" <<<"$pub_response" ||
				fail "$PACKAGE $full_version is already on pub.dev"
			;;
		404) ;;
		*) fail "pub.dev did not answer ($pub_status) for $PUB_PACKAGE_API" ;;
	esac
	# Validated while the tree is clean: pub warns about modified files, and any
	# warning fails the dry run
	echo "--- Validating the package for pub.dev"
	if ! report="$(flutter pub publish --dry-run 2>&1)"; then
		# The current version has no changelog entry when it shipped without the
		# package; this release writes its own, so that warning alone is fine
		{ grep -q '^Package has 1 warning' <<<"$report" &&
			grep -qF "$CHANGELOG doesn't mention current version ($current)" <<<"$report"; } ||
			fail "pub.dev would reject or warn about $PACKAGE: run flutter pub publish --dry-run"
	fi
}
if "$with_package"; then check_package; fi

# --- The changelog ----------------------------------------------------------
# Sets section to this release's changelog entry
write_section() {
	local listed previous_tag since="" changes
	# Since the last version the changelog lists, tagged with its build number
	# (a test build) or without (a version): builds shipped without the package
	# are not listed. With no such tag, since the commit that last set pubspec's
	# version
	listed="$(sed -n 's/^## \[\([^]]*\)\].*/\1/p' "$CHANGELOG" | sed -n 1p)"
	for previous_tag in "v$(version_name "$listed")" "v$listed"; do
		if git rev-parse --quiet --verify "refs/tags/$previous_tag" >/dev/null; then
			since="$previous_tag"
		fi
	done
	if [ -z "$since" ]; then
		since="$(git log -1 --format=%H -G'^version:' -- "$PUBSPEC")"
		[ -n "$since" ] || fail "no tag $previous_tag and no commit setting $PUBSPEC's version"
		echo "No tag $previous_tag: listing the commits since $(git log -1 --format='%h %s' "$since")"
	fi
	git merge-base --is-ancestor "$since" HEAD ||
		fail "$since is not in $RELEASE_BRANCH's history"
	changes="$(git log --no-merges --format='%s' "$since..HEAD" |
		{ grep -v "$RELEASE_COMMIT_PATTERN" || true; } | markdown_text | sed 's/^/- /')"
	[ -n "$changes" ] || fail "nothing new to publish since $since; to ship the apps again: tool/release.sh $TEST_BUILD --only android,ios,$DESKTOP"
	# The heading names the full version, build included, as pub.dev checks the
	# changelog mentions the version it publishes.
	section="## [$full_version] - $(date +%Y-%m-%d)

### Change

$changes"
}
section=""
if "$with_package"; then write_section; fi

# --- Confirm ------------------------------------------------------------------
# Prints where this release goes, one destination a line
print_destinations() {
	local store
	for store in ${stores[@]+"${stores[@]}"}; do echo "  - $("target_label_$store")"; done
	if is_test_build; then
		if "$with_desktop"; then echo "  - Desktop: a GitHub pre-release"; fi
	else
		echo "  - Desktop: the latest GitHub Release, offered to running apps"
	fi
	if "$with_package"; then echo "  - pub.dev: the $PACKAGE package, for good"; fi
	echo "  - Web: paint.vteam.com, once CI passes"
}

choices="y/N"
if "$with_package"; then choices="y/N/e=edit"; fi
while true; do
	[ -z "$section" ] || printf '\n%s\n' "$section"
	printf '\nRelease %s -> %s, tagged %s, to:\n' "$current" "$full_version" "$tag"
	print_destinations
	unpushed="$(git rev-list --count "$REMOTE/$RELEASE_BRANCH..HEAD")"
	[ "$unpushed" -eq 0 ] || echo "This also pushes $unpushed commit(s) not on $REMOTE yet"
	[ -z "$stale_tag" ] ||
		echo "Tag $tag, never pushed, moves from $stale_tag to this release"
	printf 'Go? [%s] ' "$choices"
	read -r answer
	case "$answer" in
		[Yy]) break ;;
		[Ee])
			[ -n "$section" ] || continue
			draft="$(mktemp)"
			printf '%s\n' "$section" >"$draft"
			"${EDITOR:-vi}" "$draft"
			section="$(cat "$draft")"
			rm -f "$draft"
			;;
		*) fail "cancelled" ;;
	esac
done

# --- Set the version, then check ---------------------------------------------
# Until the commit, any failure puts the files back as they were
trap 'restore_release_files "$CHANGELOG"' EXIT
write_version "$PUBSPEC" "$full_version"
write_version_model "$full_version" "$VERSION_FILE"
flutter pub get --enforce-lockfile >/dev/null

if ! "$with_package"; then
	echo "--- Analyze (CI runs the tests on the pushed commit)"
	flutter analyze --no-pub
else
	# The new release goes above the one before, under the file's introduction
	SECTION="$section" awk '
		!added && /^## / { print ENVIRON["SECTION"]; print ""; added = 1 }
		{ print }
		END { if (!added) { print ""; print ENVIRON["SECTION"] } }
	' "$CHANGELOG" >"$CHANGELOG.new"
	mv "$CHANGELOG.new" "$CHANGELOG"

	echo "--- Checks (tool/check.sh)"
	tool/check.sh
fi

others="$(unexpected_changes "$CHANGELOG")"
[ -z "$others" ] ||
	fail "the checks changed more than the release files: $(echo "$others" | tr '\n' ' ')"

# --- Build ---------------------------------------------------------------------
# Every app before anything ships: a broken one costs no build number
for store in ${stores[@]+"${stores[@]}"}; do "target_build_$store"; done

# --- Commit, tag and push ----------------------------------------------------
# Pushed before the stores see the builds: a store never takes a build number
# twice, so main must already record it
stage_release_files "$CHANGELOG"
git commit --quiet -m "$(release_commit_message "$tag")"
trap - EXIT
# --force moves a tag never pushed (stale_tag); one on the remote stopped above
git tag --force -a "$tag" -m "fPaint ${tag#v}" >/dev/null
if ! git push --atomic "$REMOTE" "$RELEASE_BRANCH" "$tag"; then
	git tag -d "$tag" >/dev/null
	git reset --quiet --hard HEAD~1
	fail "push rejected ($REMOTE/$RELEASE_BRANCH may have moved): the release commit and tag were removed and nothing was shipped"
fi

# --- Ship ----------------------------------------------------------------------
shipped=()
failed=()

# A new version's tag starts the workflow by itself
if ! is_test_build; then
	shipped+=("Desktop: building, then the latest GitHub Release: $WORKFLOW_URL")
elif "$with_desktop"; then
	if gh workflow run "$RELEASE_WORKFLOW" --ref "$tag"; then
		shipped+=("Desktop: building, then a pre-release once CI passes: $WORKFLOW_URL")
	else
		failed+=("Desktop: retry with: gh workflow run $RELEASE_WORKFLOW --ref $tag")
	fi
fi

if "$with_package"; then
	echo "--- Publishing $PACKAGE $full_version to pub.dev"
	# --force answers pub's own confirmation, given above
	if flutter pub publish --force; then
		shipped+=("pub.dev: https://pub.dev/packages/$PACKAGE/versions/$full_version")
	else
		failed+=("pub.dev: retry from this commit with: flutter pub publish --force")
	fi
fi

for store in ${stores[@]+"${stores[@]}"}; do
	if "target_ship_$store"; then
		shipped+=("$("target_note_$store")")
	else
		failed+=("$("target_label_$store"): fix the cause, then: tool/release.sh $TEST_BUILD --only $store (a new build number, as this one is spent)")
	fi
done

# --- Summary -------------------------------------------------------------------
echo -e "\n${BLUE}$tag${NC}"
for line in ${shipped[@]+"${shipped[@]}"}; do echo -e "${GREEN}✅ $line${NC}"; done
for line in ${failed[@]+"${failed[@]}"}; do echo -e "${RED}❌ $line${NC}"; done
[ "${#failed[@]}" -eq 0 ]
