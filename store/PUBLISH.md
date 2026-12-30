# Releasing to testers

The fPaint app goes to testers on **TestFlight** and a **Google Play**
testing track (Open testing) with the command that releases every platform,
run on the maintainer's Mac:

```bash
tool/release.sh build                    # a test build, on every platform
tool/release.sh build --only android,ios # the stores alone
WHAT_TO_TEST="Try the new ruler" tool/release.sh build
tool/release.sh patch                    # a new version, on every platform
```

[DEVELOPMENT.md](../DEVELOPMENT.md#releasing) compares the two kinds of release
and lists the steps. This page covers the stores.

Every release raises the build number. A test build keeps the version name
(`2.4.0+9` → `2.4.0+10`): Apple fully reviews only the first build of a
version name for TestFlight's external testers, and later builds of that name
usually pass at once. So the first build after a new version waits longest.
Once the one-time setup below is done, nothing asks for a person: no Xcode
login, no store web page.

## The store steps

1. Before changing anything, the credentials of each store are checked.
2. The `.aab` and the `.ipa` are built before the release is committed. The
   `.ipa` is signed with an Apple Distribution certificate and an App Store
   profile that the script makes itself through the App Store Connect API (see
   [Signing](#signing)).
3. After the push, [`tool/play_upload.sh`](../tool/play_upload.sh) uploads the
   bundle to Play, and
   [`tool/testflight_upload.sh`](../tool/testflight_upload.sh) the `.ipa` to App
   Store Connect. Then
   [`tool/testflight_distribute.sh`](../tool/testflight_distribute.sh) waits
   for Apple's processing, fills in **What to Test**, adds the build to every
   beta group and submits it to Beta App Review for external groups.

If a store fails after the push, retry with a new test build
(`tool/release.sh build --only ios`), because the stores refuse a build number
twice. If only the TestFlight hand-off fails, finish it with
`tool/testflight_distribute.sh`, which can safely run again.

## One-time setup

The repo is public, so no credential, account name or ID is stored in it:
each lives on the releasing Mac, in a git-ignored file or the Keychain.

| What | Where | Used for |
| --- | --- | --- |
| Upload keystore | `~/fpaint-upload.jks`, `android/key.properties` and the Keychain item `fpaint-upload-keystore` | Signing the `.aab` |
| Play service account | `tool/publish.local.conf` | Uploading the `.aab` |
| `gcloud` login | `gcloud auth login` | Minting a one-hour Google Play token |
| App Store Connect API key | `~/.appstoreconnect/private_keys/AuthKey_<id>.p8` | Signing and uploading the `.ipa` |
| App Store Connect issuer id | `~/.appstoreconnect/issuer_id` | The same |
| Signing team | `ios/Flutter/Signing.xcconfig` | The Team ID, for Xcode and the export |
| Apple Distribution certificate | `~/Library/Keychains/vteam-signing.keychain-db`, its password in the login Keychain (`vteam-signing-keychain`) | Signing the `.ipa`; made by the script |

The settings that can be public live in
[`tool/publish.conf`](../tool/publish.conf): the package name
`com.vteam.fpaint` and the Play track (`beta`, which is Open testing).
The account names live in `tool/publish.local.conf` (git-ignored; copy
[`tool/publish.local.conf.example`](../tool/publish.local.conf.example)).
These environment variables override both:

| Variable | Default |
| --- | --- |
| `PLAY_TRACK` | `beta` (Open testing); `alpha` is Closed testing, `internal` Internal testing |
| `PLAY_RELEASE_STATUS` | `completed`; `draft` leaves the release for you to roll out in Play Console |
| `PLAY_SERVICE_ACCOUNT` | The one in `tool/publish.local.conf` |
| `PLAY_GCLOUD_ACCOUNT` | The one in `tool/publish.local.conf`, else `gcloud`'s active account |
| `FPAINT_UPLOAD_KEYSTORE_PASSWORD` | The Keychain item that `android/key.properties` names |

### Android upload key

fPaint has its own upload key (Play App Signing keeps the real signing key).
To make it, run the commands below. The first one asks for a new password (6 characters at
least), twice. Put no comment after it: zsh passes `# …` on as arguments
unless `interactivecomments` is set, and `security` then only prints its
usage.

```bash
security add-generic-password -a "$USER" -s fpaint-upload-keystore -w
keytool -genkeypair -v -keystore ~/fpaint-upload.jks -storetype PKCS12 \
  -keyalg RSA -keysize 2048 -validity 10000 -alias upload \
  -storepass "$(security find-generic-password -s fpaint-upload-keystore -w)" \
  -dname "CN=fPaint"
cp android/key.properties.example android/key.properties
```

Then set `storeFile` in `android/key.properties` to the keystore's path.
`android/key.properties` and `*.jks` are git-ignored. Without the file,
`flutter build appbundle --release` stops rather than sign with the debug
key.

**Back up the keystore and its password** (`security find-generic-password
-s fpaint-upload-keystore -w` prints it). Losing either means asking Google
to reset the upload key.

### Google Play

1. **Create the app.** In Play Console, **Create app**: "Paint by
   VTeam", default language English (United States), free, package
   `com.vteam.fpaint` (set by the first upload). The listing and the **App
   content** answers are in [README.md](README.md).
2. **Set up the open track.** **Test and release → Testing → Open
   testing** (id `beta`): add the countries and a feedback address. Anyone can
   join, so it needs no testers list. If the page says "This track is paused",
   choose **Resume track** and send that change for review too.
3. **A service account for uploads.** It has no key: your `gcloud` login
   signs a one-hour token for each release, which needs the **Service
   Account Token Creator** role on it. Make it in a Google Cloud project of
   yours (`<project>` and `<name>` below are yours to choose):

   ```bash
   P=<project>
   gcloud services enable androidpublisher.googleapis.com iamcredentials.googleapis.com --project $P
   gcloud iam service-accounts create <name> --project $P \
     --display-name "fPaint Play publisher"
   gcloud iam service-accounts add-iam-policy-binding \
     <name>@$P.iam.gserviceaccount.com --project $P \
     --member="user:$(gcloud config get-value account)" \
     --role=roles/iam.serviceAccountTokenCreator
   cp tool/publish.local.conf.example tool/publish.local.conf
   ```

   Set `PLAY_SERVICE_ACCOUNT_DEFAULT` in `tool/publish.local.conf` to
   `<name>@<project>.iam.gserviceaccount.com`. Then, in Play Console, **Users
   and permissions → Invite new users**: that address, and under **App
   permissions** add fPaint with **View app information (read-only)**,
   **Release apps to testing tracks** and **Manage testing tracks and edit
   tester lists**.

4. **First upload only.** Google accepts only draft releases until the app
   has a reviewed one. Release with
   `PLAY_RELEASE_STATUS=draft tool/release.sh build --only android`, then
   roll the draft out in Play Console. Later releases need neither.

A personal developer account created after November 2023 must also run a
closed test with at least 12 testers for 14 days in a row before Google
grants production access, and open testing opens only after that. Until
then, release with `PLAY_TRACK=alpha`.

### Apple

1. **The app record.** In App Store Connect, **Apps → +**, with bundle id
   `com.vteam.fpaint`, under the team of `ios/Flutter/Signing.xcconfig`.
2. **API key.** **Users and Access → Integrations → App Store Connect API**:
   a team key with the **Admin** role, which making the distribution
   certificate and profile needs. Put its `.p8` file in
   `~/.appstoreconnect/private_keys/`; the first release asks for the issuer
   id once and saves it in `~/.appstoreconnect/issuer_id`.
3. **Testers.** In **TestFlight**, an internal group **Team** with access to
   every build: its testers, who must be App Store Connect users, get each
   build once Apple has processed it, with no review. An external group
   **Testers** for everyone else. Add people to a group, never to a single
   build: an invite to a build covers that build only, while each release is
   added to every group (and an external group's build to Beta App Review).
4. **Test Information.** In **TestFlight → Test Information**, fill in the
   beta app description, the feedback email and the Beta App Review contact.
   Apple wants them before the first external build; they are personal, so
   they stay out of the repo. The listing text in
   [`app_store/en-US/description.txt`](app_store/en-US/description.txt) and
   [`app_store/review_information/notes.txt`](app_store/review_information/notes.txt)
   fit there.
5. **Signing team.** Copy `ios/Flutter/Signing.xcconfig.example` to
   `ios/Flutter/Signing.xcconfig` (git-ignored) and set the Team ID.

Export compliance is answered in the app (`ITSAppUsesNonExemptEncryption`
is false in [`ios/Runner/Info.plist`](../ios/Runner/Info.plist)).

### Signing

[`tool/targets/ios.sh`](../tool/targets/ios.sh) signs with the API key
alone; no Apple account need be signed in to Xcode.

- **The certificate.** The first release on a Mac (and after a year, when it
  expires) makes an Apple Distribution certificate through the API. The
  private key is made on the Mac and kept, with the certificate, in a
  keychain of its own, `vteam-signing.keychain-db`. Its password is random
  and kept in the login Keychain, so the script can unlock it and `codesign`
  may use the key with no one at the Mac. In the login Keychain itself,
  `codesign` would need the Mac's password (`errSecInternalComponent`). The
  VTeam apps share this keychain (Fala's release made it): Apple allows a
  team only a few distribution certificates. To release from another Mac, revoke the old
  certificate under Certificates, Identifiers & Profiles first if the limit
  is reached.
- **The profile.** Each release finds the App Store profile "fPaint App
  Store" made with the team's distribution certificates, or makes it again
  (when a certificate was revoked or added), and installs it.
- **The export.** Flutter builds the archive unsigned
  (`flutter build ipa --no-codesign`); `xcodebuild -exportArchive` signs it
  manually with that certificate and profile. Xcode's automatic signing
  would want cloud-managed certificates, which the key may not use.

## Troubleshooting

| Symptom | Fix |
| --- | --- |
| `Package not found: com.vteam.fpaint` | The Play app doesn't exist yet, or the service account lacks it: Google Play steps 1 and 3. |
| `No Play service account` | Google Play step 3: `tool/publish.local.conf`. |
| `… can't get a Google Play token for …` | Your `gcloud` login lacks the Token Creator role on the account, or isn't the active one: Google Play step 3, or set `PLAY_GCLOUD_ACCOUNT_DEFAULT` in `tool/publish.local.conf`. |
| Play: `Only releases with status draft may be created on draft app` | Google Play step 4. |
| Play: `Edit … was not committed` | Nothing reached the track. Fix Google's reason, printed above it, then release again with `--only android`. |
| `No App Store Connect app has bundle id com.vteam.fpaint` | Apple step 1. |
| `Set DEVELOPMENT_TEAM in ios/Flutter/Signing.xcconfig` | Apple step 5. |
| `No TestFlight group yet` | Apple step 3, then `tool/testflight_distribute.sh`. |
| `<group> has no testers` | Add people to that group (Apple step 3). No new build is needed. |
| `Apple did not take … for Beta App Review` | Fix the reason printed above it (missing information: Apple step 4), then `tool/testflight_distribute.sh`. |
| `Could not make an Apple Distribution certificate`: `maximum number of certificates` | Revoke an unused one under Certificates, Identifiers & Profiles, then release again. |
| `errSecInternalComponent` when signing | `codesign` could not use the certificate's key. If macOS named another keychain than `vteam-signing`, the wrong certificate was picked. If it is `vteam-signing` that fails, remake it, knowing Fala, fPaint, Mural and Story all sign with it: delete `~/Library/Keychains/vteam-signing.keychain-db` and the `vteam-signing-keychain` Keychain item, revoke the certificate, release again. |
| `Push rejected` | Someone pushed to `main` meanwhile. Pull, then release again; nothing was uploaded. |
| Play: `Version code N has already been used`, or altool: `The bundle version must be higher` | That build number is spent: `tool/release.sh build --only <store>`. |
