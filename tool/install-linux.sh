#!/bin/sh
# Installs fPaint for the current user on Linux, including Ubuntu.
#
# Usage:
#   curl -fsSL https://raw.githubusercontent.com/vteam-com/fPaint/main/tool/install-linux.sh | sh
#   sh tool/install-linux.sh [--uninstall] [--version VERSION]
#
# The installer downloads the release bundle (or takes a local tarball from
# FPAINT_ARCHIVE), puts it in FPAINT_INSTALL_DIR, links `fpaint` into
# FPAINT_BIN_DIR and installs the desktop entry and icon into XDG_DATA_HOME, the
# same integration the Linux runner publishes on first launch (see
# linux/runner/my_application.cc).

set -eu

APP_ID="com.vteam.fpaint"
ASSET_NAME="fPaint-linux.tar.gz"
RELEASES_URL="https://github.com/vteam-com/fPaint/releases"
LATEST_DOWNLOAD_URL="$RELEASES_URL/latest/download/$ASSET_NAME"
ICON_SIZE_DIRECTORY="512x512"
DOWNLOAD_RETRIES="3"
DESKTOP_DATABASE_PROGRAM="update-desktop-database"
ICON_CACHE_PROGRAM="gtk-update-icon-cache"

EXIT_OK="0"
EXIT_ERROR="1"
EXIT_USAGE="2"

usage() {
	status="$1"
	if [ "$status" -eq "$EXIT_OK" ]; then
		cat <<'EOF'
Installs fPaint for the current user on Linux, including Ubuntu.

Usage:
  tool/install-linux.sh [options]

Options:
  --version VERSION  Install that release (e.g. 2.4.1 or v2.4.1) instead of
                     the latest stable release
  --uninstall        Remove the installed bundle, desktop entry, icon and
                     `fpaint` link (documents and preferences are kept)
  -h, --help         Show this help

Environment:
  FPAINT_INSTALL_DIR  Install directory
                      (default: ${XDG_DATA_HOME:-$HOME/.local/share}/fpaint)
  FPAINT_BIN_DIR      Directory for the `fpaint` launcher
                      (default: $HOME/.local/bin)
  FPAINT_ARCHIVE      Local fPaint-linux.tar.gz to install instead of
                      downloading a release
EOF
	else
		cat >&2 <<'EOF'
Usage: tool/install-linux.sh [--uninstall] [--version VERSION] [--help]
EOF
	fi
	exit "$status"
}

fail() {
	printf 'fpaint installer: %s\n' "$*" >&2
	exit "$EXIT_ERROR"
}

download_file() {
	url="$1"
	output="$2"
	if command -v curl >/dev/null 2>&1; then
		curl --fail --location --retry "$DOWNLOAD_RETRIES" --output "$output" "$url"
	elif command -v wget >/dev/null 2>&1; then
		wget --output-document="$output" "$url"
	else
		fail "curl or wget is required to download fPaint"
	fi
}

refresh_desktop_caches() {
	if command -v "$DESKTOP_DATABASE_PROGRAM" >/dev/null 2>&1 && [ -d "$applications_dir" ]; then
		"$DESKTOP_DATABASE_PROGRAM" "$applications_dir" >/dev/null 2>&1 || true
	fi
	if command -v "$ICON_CACHE_PROGRAM" >/dev/null 2>&1 && [ -d "$icons_theme_dir" ]; then
		"$ICON_CACHE_PROGRAM" --quiet --ignore-theme-index "$icons_theme_dir" >/dev/null 2>&1 || true
	fi
}

uninstall=0
version=""
while [ "$#" -gt 0 ]; do
	case "$1" in
		--uninstall)
			uninstall=1
			shift
			;;
		--version)
			[ "$#" -ge 2 ] || usage "$EXIT_USAGE"
			version="$2"
			shift 2
			;;
		-h | --help)
			usage "$EXIT_OK"
			;;
		*)
			usage "$EXIT_USAGE"
			;;
	esac
done

[ -n "${HOME:-}" ] || fail "HOME is not set"

data_dir="${XDG_DATA_HOME:-$HOME/.local/share}"
install_dir="${FPAINT_INSTALL_DIR:-$data_dir/fpaint}"
bin_dir="${FPAINT_BIN_DIR:-$HOME/.local/bin}"
applications_dir="$data_dir/applications"
icons_theme_dir="$data_dir/icons/hicolor"
icon_dir="$icons_theme_dir/$ICON_SIZE_DIRECTORY/apps"
desktop_entry="$applications_dir/$APP_ID.desktop"
icon_file="$icon_dir/$APP_ID.png"
executable="$install_dir/fpaint"
bin_link="$bin_dir/fpaint"

case "$install_dir" in
	"" | "/" | "$HOME" | "$HOME/")
		fail "Refusing to use $install_dir as the install directory"
		;;
esac

if [ "$uninstall" -eq 1 ]; then
	if [ -L "$bin_link" ]; then
		link_target="$(readlink "$bin_link" 2>/dev/null || true)"
		if [ "$link_target" = "$executable" ]; then
			rm -f "$bin_link"
		fi
	fi
	if [ -f "$desktop_entry" ] && grep -qF "Exec=\"$executable\"" "$desktop_entry"; then
		rm -f "$desktop_entry"
	fi
	rm -f "$icon_file"
	rm -rf "$install_dir"
	refresh_desktop_caches
	printf 'Removed fPaint from %s\n' "$install_dir"
	printf 'Documents, drafts and preferences remain in %s/%s\n' "$data_dir" "$APP_ID"
	exit "$EXIT_OK"
fi

if [ -e "$bin_link" ] && [ ! -L "$bin_link" ]; then
	fail "$bin_link exists and is not a symbolic link; move it aside and run again"
fi
command -v tar >/dev/null 2>&1 || fail "tar is required to unpack fPaint"

download_url="$LATEST_DOWNLOAD_URL"
if [ -n "$version" ]; then
	version="${version#v}"
	[ -n "$version" ] || fail "Version cannot be empty"
	case "$version" in
		*[!0-9A-Za-z._+-]*)
			fail "Invalid version: $version"
			;;
	esac
	download_url="$RELEASES_URL/download/v$version/$ASSET_NAME"
fi

work_dir=""
staged_dir=""
backup_dir=""
cleanup() {
	[ -z "$work_dir" ] || rm -rf "$work_dir"
	[ -z "$staged_dir" ] || rm -rf "$staged_dir"
	[ -z "$backup_dir" ] || rm -rf "$backup_dir"
}
trap cleanup 0
trap 'exit 1' 1 2 15

work_dir="$(mktemp -d "${TMPDIR:-/tmp}/fpaint-install.XXXXXX")"
archive="$work_dir/$ASSET_NAME"

if [ -n "${FPAINT_ARCHIVE:-}" ]; then
	[ -f "$FPAINT_ARCHIVE" ] || fail "Archive not found: $FPAINT_ARCHIVE"
	cp "$FPAINT_ARCHIVE" "$archive"
else
	printf 'Downloading %s\n' "$download_url"
	download_file "$download_url" "$archive" || fail "Download failed: $download_url"
fi

unpack_dir="$work_dir/unpacked"
mkdir -p "$unpack_dir"
tar -xzf "$archive" -C "$unpack_dir" || fail "Could not unpack $archive"
new_bundle="$unpack_dir/bundle"
[ -x "$new_bundle/fpaint" ] || fail "$ASSET_NAME does not contain bundle/fpaint"
desktop_source="$new_bundle/share/applications/$APP_ID.desktop"
icon_source="$new_bundle/share/icons/hicolor/$ICON_SIZE_DIRECTORY/apps/$APP_ID.png"
[ -f "$desktop_source" ] || fail "$ASSET_NAME does not contain the desktop entry"
[ -f "$icon_source" ] || fail "$ASSET_NAME does not contain the application icon"

install_parent="$(dirname "$install_dir")"
mkdir -p "$install_parent" "$bin_dir" "$applications_dir" "$icon_dir"
staged_dir="$(mktemp -d "$install_parent/.fpaint-install.XXXXXX")"
cp -a "$new_bundle/." "$staged_dir/"

if [ -e "$install_dir" ] || [ -L "$install_dir" ]; then
	backup_dir="$install_parent/.fpaint-backup.$$"
	rm -rf "$backup_dir"
	mv "$install_dir" "$backup_dir"
	if ! mv "$staged_dir" "$install_dir"; then
		mv "$backup_dir" "$install_dir"
		backup_dir=""
		fail "Could not replace $install_dir"
	fi
	rm -rf "$backup_dir"
	backup_dir=""
else
	mv "$staged_dir" "$install_dir"
fi
staged_dir=""

ln -sfn "$executable" "$bin_link"

patched_entry="$work_dir/desktop-entry"
while IFS= read -r line || [ -n "$line" ]; do
	case "$line" in
		Exec=*) printf 'Exec="%s" %%f\n' "$executable" ;;
		Icon=*) printf 'Icon=%s\n' "$icon_file" ;;
		*) printf '%s\n' "$line" ;;
	esac
done < "$desktop_source" > "$patched_entry"
cp "$icon_source" "$icon_file"
mv "$patched_entry" "$desktop_entry"
refresh_desktop_caches

printf 'Installed fPaint to %s\n' "$install_dir"
printf 'Added fPaint to the application menu (%s)\n' "$desktop_entry"
case ":$PATH:" in
	*":$bin_dir:"*) ;;
	*)
		printf 'Add %s to your PATH to run fpaint from a terminal.\n' "$bin_dir"
		;;
esac
printf 'Run "fpaint" or open fPaint from the application menu.\n'
