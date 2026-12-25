#!/bin/bash
# Sourced by the bash tools (the release scripts, testflight_distribute.sh):
# output colors, and failing with a message.

# shellcheck disable=SC2034 # used by the scripts that source this file.
{
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color
}

# Prints $1 in red and exits.
fail() {
	echo -e "${RED}❌ $1${NC}" >&2
	exit 1
}

# Fails unless command $1 is installed; $2, when given, says how to get it.
require_tool() {
	command -v "$1" >/dev/null || fail "$1 is not installed${2:+ ($2)}."
}

# Fails unless every command named is installed.
require_tools() {
	local tool
	for tool in "$@"; do require_tool "$tool"; done
}
