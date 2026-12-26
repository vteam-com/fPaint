#!/bin/bash
# Sourced by tool/store_config.sh, tool/play_auth.sh and tool/play_upload.sh:
# calls to the Google Play Developer API with an access token, and nothing
# else.

# The Play Developer API base for package $1; with a second argument
# "upload", its media-upload twin.
play_api_url() {
	echo "https://androidpublisher.googleapis.com/${2:+$2/}androidpublisher/v3/applications/$1"
}

# Prints the message of Google API error response $1 (the raw response when
# it has none).
google_error() {
	jq -r '.error.message // .' <<< "$1" 2> /dev/null || echo "$1"
}

# Calls the Play Developer API with PLAY_ACCESS_TOKEN and prints the
# response. On an HTTP error, prints Google's message to stderr and fails.
play() {
	local response
	if ! response=$(curl --fail-with-body --silent --show-error \
		-H "Authorization: Bearer $PLAY_ACCESS_TOKEN" "$@"); then
		echo "Google Play: $(google_error "$response")" >&2
		return 1
	fi
	echo "$response"
}
