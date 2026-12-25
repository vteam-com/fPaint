#!/bin/bash

# =============================================================================
# fPaint - TestFlight upload
# =============================================================================
# Uploads an .ipa to App Store Connect, where it reaches TestFlight once Apple
# finishes processing it. Used by tool/store_release.sh.
#
# Authenticates with an App Store Connect API key whose private key is at
# ~/.appstoreconnect/private_keys/AuthKey_<ASC_API_KEY_ID>.p8.
#
# Usage: tool/testflight_upload.sh <path/to/app.ipa>
# Env:   ASC_API_KEY_ID, ASC_API_ISSUER_ID
# =============================================================================

# Exit on errors, unset variables, and failed pipeline commands.
set -euo pipefail

IPA_FILE="${1:?Usage: $0 <path/to/app.ipa>}"
: "${ASC_API_KEY_ID:?}" "${ASC_API_ISSUER_ID:?}"

xcrun altool --upload-package "$IPA_FILE" \
	--api-key "$ASC_API_KEY_ID" --api-issuer "$ASC_API_ISSUER_ID"
echo "Uploaded $IPA_FILE to App Store Connect"
