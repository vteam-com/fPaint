#!/bin/bash
# Sourced by tool/release.sh: App Store Connect TestFlight. Uses the App
# Store Connect key settings of tool/store_config.sh, for everything: no
# Apple account need be signed in to Xcode.

# shellcheck source=../asc_api.sh
. tool/asc_api.sh

IPA_DIR="build/ios/ipa"
ARCHIVE_PATH="build/ios/archive/Runner.xcarchive"
EXPORT_OPTIONS="build/ios/ExportOptions.plist"
# A keychain of its own for the distribution certificate, unlocked by the
# script with a random password kept in the login Keychain (SIGNING_SERVICE):
# codesign may use its key with no one at the Mac. In the login Keychain it
# would need the Mac's password (errSecInternalComponent). The VTeam apps
# share it (Fala's release made it): Apple allows a team only a few
# distribution certificates.
SIGNING_KEYCHAIN="$HOME/Library/Keychains/vteam-signing.keychain-db"
SIGNING_SERVICE="vteam-signing-keychain"
# The common name of the certificate's request; Apple names the certificate
# after the account anyway.
SIGNING_CSR_SUBJECT="/CN=Store release"
PROFILES_DIR="$HOME/Library/MobileDevice/Provisioning Profiles"
PROFILE_NAME="fPaint App Store"
# macOS's own openssl (LibreSSL): its .p12 files are ones the Keychain reads.
SYSTEM_OPENSSL=/usr/bin/openssl

target_label_ios() { echo "TestFlight"; }

# Makes SIGNING_KEYCHAIN (and its password) the first time, unlocks it, and
# puts it in the keychains codesign searches.
open_signing_keychain() {
	local pass
	if ! pass=$(security find-generic-password -s "$SIGNING_SERVICE" -w 2> /dev/null); then
		pass=$("$SYSTEM_OPENSSL" rand -hex 24)
		security add-generic-password -s "$SIGNING_SERVICE" -a "$USER" -w "$pass"
	fi
	[ -f "$SIGNING_KEYCHAIN" ] || security create-keychain -p "$pass" "$SIGNING_KEYCHAIN"
	security unlock-keychain -p "$pass" "$SIGNING_KEYCHAIN"
	security set-keychain-settings "$SIGNING_KEYCHAIN"
	if ! security list-keychains -d user | grep -qF "$SIGNING_KEYCHAIN"; then
		# shellcheck disable=SC2046 # one keychain path per word, as listed.
		security list-keychains -d user -s "$SIGNING_KEYCHAIN" \
			$(security list-keychains -d user | tr -d '"')
	fi
}

# Prints the SHA-1 fingerprint of the team's Apple Distribution certificate
# in SIGNING_KEYCHAIN that has its private key, or nothing when there is none.
distribution_identity() {
	security find-identity -v -p codesigning "$SIGNING_KEYCHAIN" \
		| awk -v team="($APPLE_TEAM_ID)\"" \
			'/"Apple Distribution: / && index($0, team) && !found { print $2; found = 1 }'
}

# Makes an Apple Distribution certificate through the App Store Connect API
# and puts it, with a private key made here, in SIGNING_KEYCHAIN, where
# codesign may use it. Once per Mac and year: Apple allows a team only a few.
make_distribution_identity() {
	local work body response pass
	work=$(mktemp -d)
	"$SYSTEM_OPENSSL" genrsa -out "$work/key.pem" 2048 2> /dev/null
	"$SYSTEM_OPENSSL" req -new -key "$work/key.pem" -subj "$SIGNING_CSR_SUBJECT" -out "$work/csr.pem"
	body=$(jq -n --rawfile csr "$work/csr.pem" \
		'{data: {type: "certificates", attributes: {certificateType: "DISTRIBUTION", csrContent: $csr}}}')
	if ! response=$(asc_send POST certificates "$body"); then
		rm -rf "$work"
		return 1
	fi
	jq -r .data.attributes.certificateContent <<< "$response" | base64 -d > "$work/cert.der"
	"$SYSTEM_OPENSSL" x509 -inform DER -in "$work/cert.der" -out "$work/cert.pem"
	pass=$("$SYSTEM_OPENSSL" rand -hex 16)
	"$SYSTEM_OPENSSL" pkcs12 -export -inkey "$work/key.pem" -in "$work/cert.pem" \
		-out "$work/identity.p12" -passout "pass:$pass"
	security import "$work/identity.p12" -k "$SIGNING_KEYCHAIN" -P "$pass" \
		-T /usr/bin/codesign > /dev/null
	rm -rf "$work"
	security set-key-partition-list -S apple-tool:,apple:,codesign: -s \
		-k "$(security find-generic-password -s "$SIGNING_SERVICE" -w)" "$SIGNING_KEYCHAIN" > /dev/null
}

# Prints the id of the App Store profile of PACKAGE_NAME (PROFILE_NAME),
# made with every Apple Distribution certificate of the team, after
# installing it where Xcode looks. One that is not active or not made with
# exactly those certificates (one revoked or made since: Apple keeps calling
# it active for a while) is deleted and made again.
app_store_profile() {
	local named certificates profile bundle_id body
	named="$ASC_API/profiles?filter%5Bname%5D=$(jq -rn --arg n "$PROFILE_NAME" '$n|@uri')&include=certificates"
	certificates=$(asc_get "$ASC_API/certificates?filter%5BcertificateType%5D=DISTRIBUTION" \
		| jq -c '[.[].id] | sort') || return 1
	profile=$(asc_get "$named" | jq -c --argjson certificates "$certificates" \
		'[.[] | select(.attributes.profileState == "ACTIVE"
			and ([.relationships.certificates.data[]?.id] | sort) == $certificates)] | .[0] // empty') \
		|| return 1
	if [ -z "$profile" ]; then
		asc_get "$named" | jq -r '.[].id' \
			| while read -r stale; do asc_send DELETE "profiles/$stale" '' > /dev/null; done
		bundle_id=$(asc_get "$ASC_API/bundleIds?filter%5Bidentifier%5D=$PACKAGE_NAME" \
			| jq -r --arg id "$PACKAGE_NAME" '[.[] | select(.attributes.identifier == $id)][0].id // empty')
		[ -n "$bundle_id" ] || { echo "No bundle id $PACKAGE_NAME in the team." >&2; return 1; }
		body=$(jq -n --arg name "$PROFILE_NAME" --arg bundle "$bundle_id" --argjson certificates "$certificates" \
			'{data: {type: "profiles", attributes: {name: $name, profileType: "IOS_APP_STORE"},
			  relationships: {bundleId: {data: {type: "bundleIds", id: $bundle}},
							  certificates: {data: [$certificates[] | {type: "certificates", id: .}]}}}}')
		profile=$(asc_send POST profiles "$body" | jq -c .data) || return 1
	fi
	mkdir -p "$PROFILES_DIR"
	jq -r .attributes.profileContent <<< "$profile" \
		| base64 -d > "$PROFILES_DIR/$(jq -r .attributes.uuid <<< "$profile").mobileprovision"
	jq -r .attributes.uuid <<< "$profile"
}

# Fails unless this Mac can build, sign and upload to App Store Connect, and
# the app is there to upload to (before a long build, not after it). Makes
# the distribution certificate the first time.
target_check_ios() {
	require_tool xcrun "install Xcode"
	[ -n "$APPLE_TEAM_ID" ] && [ "$APPLE_TEAM_ID" != "YOUR_TEAM_ID" ] ||
		fail "Set DEVELOPMENT_TEAM in ios/Flutter/Signing.xcconfig (copy Signing.xcconfig.example); see store/PUBLISH.md."
	asc_require_credentials
	[ -n "$(asc_app)" ] \
		|| fail "No App Store Connect app has bundle id $PACKAGE_NAME; see store/PUBLISH.md (Apple, step 1)."
	open_signing_keychain
	if [ -z "$(distribution_identity)" ]; then
		echo -e "${YELLOW}🔑 No Apple Distribution certificate here: making one...${NC}"
		{ make_distribution_identity && [ -n "$(distribution_identity)" ]; } \
			|| fail "Could not make an Apple Distribution certificate; see 'Signing' in store/PUBLISH.md."
	fi
	echo -e "${GREEN}✅ App Store Connect: key $ASC_API_KEY_ID, Apple Distribution certificate of team $APPLE_TEAM_ID${NC}"
}

# Builds the .ipa and sets IPA_FILE to it. Flutter makes the archive; Xcode
# signs it with the Apple Distribution certificate and the App Store profile
# (both made through the App Store Connect API) and exports it. Xcode's own
# automatic signing would want cloud-managed certificates, which the key may
# not use. The certificate is named by fingerprint: the team may have more
# "Apple Distribution" ones, in keychains this script does not unlock, and
# Xcode picking one of those stops to ask for that keychain's password.
target_build_ios() {
	local profile identity
	echo -e "${YELLOW}🍎 Building the iOS app...${NC}"
	rm -rf "$IPA_DIR" "$ARCHIVE_PATH"
	profile=$(app_store_profile) || fail "Could not get the App Store profile of $PACKAGE_NAME; see the error above."
	identity=$(distribution_identity)
	[ -n "$identity" ] || fail "No Apple Distribution certificate in $SIGNING_KEYCHAIN; see 'Signing' in store/PUBLISH.md."
	flutter build ipa --release --no-codesign
	cat > "$EXPORT_OPTIONS" << EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
	<key>method</key><string>app-store-connect</string>
	<key>destination</key><string>export</string>
	<key>signingStyle</key><string>manual</string>
	<key>signingCertificate</key><string>$identity</string>
	<key>provisioningProfiles</key>
	<dict><key>$PACKAGE_NAME</key><string>$profile</string></dict>
	<key>teamID</key><string>$APPLE_TEAM_ID</string>
	<key>uploadSymbols</key><true/>
</dict>
</plist>
EOF
	xcrun xcodebuild -exportArchive \
		-archivePath "$ARCHIVE_PATH" \
		-exportPath "$IPA_DIR" \
		-exportOptionsPlist "$EXPORT_OPTIONS" \
		|| fail "Xcode could not sign and export the archive; see the errors above."
	IPA_FILE=$(find "$IPA_DIR" -maxdepth 1 -name '*.ipa' -print -quit)
	[ -n "$IPA_FILE" ] || fail "xcodebuild produced no .ipa in $IPA_DIR."
}

# Uploads the .ipa, then hands it to testers once Apple has processed it;
# fails (without exiting) when App Store Connect refuses the upload. The
# build is spent once uploaded, so a failed hand-off only warns, with the
# command that finishes it.
target_ship_ios() {
	echo -e "${YELLOW}📤 Uploading to TestFlight...${NC}"
	ASC_API_KEY_ID="$ASC_API_KEY_ID" ASC_API_ISSUER_ID="$ASC_API_ISSUER_ID" \
		tool/testflight_upload.sh "$IPA_FILE" || return 1
	ASC_API_KEY_ID="$ASC_API_KEY_ID" ASC_API_ISSUER_ID="$ASC_API_ISSUER_ID" \
		tool/testflight_distribute.sh \
		|| echo -e "${YELLOW}⚠️  Uploaded, but not yet handed to testers. Finish with: tool/testflight_distribute.sh${NC}"
}

target_note_ios() { echo "TestFlight: internal testers (Team) have it now; external ones once Beta App Review passes (usually within a day, longer at holidays)."; }
