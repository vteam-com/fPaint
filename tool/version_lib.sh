# shellcheck shell=sh
# Sourced by the release scripts and tool/testflight_distribute.sh: reading
# and writing the `version:` line of pubspec.yaml, a version name and an
# optional build number (2.4.0+10). POSIX sh.

# Prints the full version (name+build) of the pubspec read from stdin.
read_version() { awk '/^version:/ { print $2; exit }'; }

# Prints the name part of full version $1: 2.4.0+10 → 2.4.0.
version_name() { echo "${1%%+*}"; }

# Prints the build number of full version $1 (2.4.0+10 → 10); nothing
# when it has none.
build_number() {
	case "$1" in
		*+*) echo "${1#*+}" ;;
	esac
}

# Sets the version line of pubspec $1 to $2.
write_version() {
	sed -i.bak -E "s|^version:.*|version: $2|" "$1"
	rm "$1.bak"
}
