#!/bin/bash
# Sourced by the two release scripts, so they stay in step: tool/release.sh
# (pub.dev and the desktop builds) and tool/store_release.sh (TestFlight and
# Google Play). Where releases come from, the files a release commits, and
# the helpers that restore, check and stage them.

# Defines the colors, fail and require_tools.
# shellcheck source=common.sh
. "$(dirname "${BASH_SOURCE[0]}")/common.sh"
# Defines read_version, version_name, build_number and write_version.
# shellcheck source=version_lib.sh
. "$(dirname "${BASH_SOURCE[0]}")/version_lib.sh"

# shellcheck disable=SC2034 # used by the scripts that source this file.
{
RELEASE_BRANCH="main"
REMOTE="origin"
PUBSPEC="pubspec.yaml"
VERSION_FILE="lib/models/version.dart"
# Files tool/check.sh regenerates; they go into the release commit.
GENERATED=(coverage fcheck_files.svg fcheck_folders.svg fcheck_loc.svg fcheck_packages.svg test/output "$VERSION_FILE")
# The subject of every release commit (release_commit_message), which the
# changelog leaves out.
RELEASE_COMMIT_PATTERN='^Release v'
}

# Prints the subject of the commit that releases tag $1 (v2.4.0, v2.4.0+10).
release_commit_message() { echo "Release $1"; }

# Puts pubspec.yaml, the generated files and [files...] back as committed.
restore_release_files() {
	git checkout --quiet -- "$PUBSPEC" "$@"
	git checkout --quiet -- "${GENERATED[@]}" 2>/dev/null || true
}

# Prints the changes outside pubspec.yaml, the generated files and
# [files...]: the checks should make none.
unexpected_changes() {
	local excludes=(":(exclude)$PUBSPEC") path
	for path in "$@" "${GENERATED[@]}"; do
		excludes+=(":(exclude)$path")
	done
	git status --porcelain -- . "${excludes[@]}"
}

# Stages pubspec.yaml, the generated files and [files...] for the release
# commit.
stage_release_files() {
	git add -- "$PUBSPEC" "$@" "${GENERATED[@]}"
}
