# Store submission

Everything needed to publish fPaint to the Apple App Store and Google Play:
listing text, graphics, screenshots, and the answers to each console's
questionnaires. The folders follow the fastlane `deliver` / `supply` layouts,
so they can be uploaded by hand or with fastlane.

| Item | App Store | Google Play |
| --- | --- | --- |
| Identifier | `com.vteam.fpaint` | `com.vteam.fpaint` |
| Version | `pubspec.yaml` (`version: name+build`) | same (`versionCode` = build) |
| Category | Graphics & Design (secondary: Productivity) | Art & Design |
| Price | Free, no in-app purchases | Free, no ads, no in-app purchases |
| Rating | 4+ | Everyone (IARC) |
| Privacy policy | <https://paint.vteam.com/privacy/> | same |
| Support | <https://github.com/vteam-com/fPaint/issues> | same |
| Languages | en-US, es-ES, fr-FR | en-US, es-ES, fr-FR |

```text
store/
├── app_store/                     fastlane deliver --metadata_path
│   ├── <locale>/                  name, subtitle, description, keywords,
│   │                              promotional_text, release_notes, *_url
│   ├── screenshots/<locale>/      iPhone 6.9" + iPad 13" (generated)
│   ├── review_information/notes.txt
│   └── copyright.txt, primary_category.txt, secondary_category.txt
└── google_play/                   fastlane supply --metadata_path
    └── <locale>/
        ├── title.txt, short_description.txt, full_description.txt
        ├── changelogs/<versionCode>.txt
        └── images/                icon.png (512), featureGraphic.png (1024×500),
                                   phoneScreenshots/, tenInchScreenshots/
```

**The store name is "Paint by VTeam"**, in every language and without a tagline.
The App Store requires a unique name, and "by VTeam" guarantees one. Everywhere
else, in the app, the code, pub.dev and GitHub, the name is "fPaint".

The App Store description never names other mobile platforms (App Review
guideline 2.3.10), and the Play description leaves out the iOS-only "edit in
place from the Files app" bullet.

## Regenerating assets

- **Screenshots**: `tool/store_screenshots.sh` renders the real app UI with the
  Alpenglow showcase painting (`test/output/final.ora`, produced by the
  painting scenario test) at each store's exact pixel size, in all three
  languages.
- **Play feature graphic**: built from `test/output/final.png` and the app icon
  with ImageMagick; redo it by hand if the artwork changes.
- **Launcher icons**: `dart run flutter_launcher_icons` (the Android adaptive
  icon settings are in `pubspec.yaml`).

## Before the first submission

### Both stores

- [ ] Deploy the web build so <https://paint.vteam.com/privacy/> is live:
      `flutter build web && firebase deploy --only hosting`. Both consoles
      reject a privacy policy URL that does not load. The app's About box links
      to it too (App Review guideline 5.1.1).
- [ ] Releasing to testers and the stores' one-time setup (upload key, API
      access, TestFlight groups) are in [PUBLISH.md](PUBLISH.md);
      `tool/release.sh` raises the build number on every upload.

### Apple App Store

- [x] **Signing team**: copy `ios/Flutter/Signing.xcconfig.example` to
      `ios/Flutter/Signing.xcconfig` (git-ignored) and set your Team ID. Xcode
      signs with it and `tool/release.sh` exports with it, so the
      public repo carries no personal Team ID. The App Store Connect record
      for `com.vteam.fpaint` must belong to that team.
- [ ] App Store Connect → the app → **App Information**: name, subtitle,
      categories, content rights ("does not contain third-party content").
- [ ] **App Privacy**: "Data Not Collected". Matches `ios/Runner/PrivacyInfo.xcprivacy`
      (no tracking, no collected data; FileTimestamp reasons C617.1 and 3B52.1
      for the recent-files list and save backups).
- [ ] **Age Rating**: answer "None" or "No" to every item, including
      "Unrestricted Web Access" (links open in Safari, not in the app) → 4+.
- [ ] **Export compliance**: already answered in `Info.plist`
      (`ITSAppUsesNonExemptEncryption` = false); no form needed.
- [ ] **Pricing and Availability**: Free, all territories.
- [ ] Version page: paste the listing text from `app_store/<locale>/`, upload
      the screenshots (iPhone 6.9" and iPad 13" sets; App Store Connect scales
      them down for smaller devices), and paste `review_information/notes.txt`
      into App Review notes. No sign-in is needed, so leave the demo account
      empty.
- [ ] Ship a build with `tool/release.sh build --only ios` (see
      [PUBLISH.md](PUBLISH.md)). Select it on the version page and submit.
- [x] App record created: Apple ID `6823639668`, listing URL
      <https://apps.apple.com/app/id6823639668> (live once approved). The
      Platforms page already links to it.

### Google Play

- [x] **Create the upload key**: done, see "Android upload key" in
      [PUBLISH.md](PUBLISH.md). Back it up somewhere safe: losing it means
      asking Google to reset it.

- [ ] Play Console → **Create app**: name "Paint by VTeam", default
      language English (United States), App, Free. Enrol in **Play App
      Signing** (the default); Google keeps the app signing key and you upload
      with the key above.
- [ ] **New personal developer accounts** (created after November 2023) must
      run a closed test with at least 12 testers for 14 consecutive days before
      production access is granted. Start the closed-testing track first if
      that applies.
- [ ] **App content** declarations:
  - Privacy policy: <https://paint.vteam.com/privacy/>
  - Ads: No
  - App access: All functionality is available without special access
  - Content rating (IARC questionnaire): category "All Other App Types";
    answer No to violence, sexuality, language, controlled substances,
    gambling; "Users can interact or exchange content": No; "Shares
    location": No; "Digital purchases": No → Everyone / PEGI 3
  - Target audience: 13 and over (choosing younger ages enrols the app in the
    Families policy, which fPaint would meet, but needs extra review)
  - Data safety: "Does your app collect or share any of the required user
    data types?" **No**. Nothing is transmitted off the device.
  - Government apps, financial features, health, news: No
- [ ] **Store listing**: paste the text from `google_play/<locale>/`, upload
      `images/icon.png`, `images/featureGraphic.png`, phone and 10" tablet
      screenshots. Category Art & Design; contact e-mail is required (it is
      shown publicly).
- [ ] Ship a build with `tool/release.sh build --only android` (the first
      one as a draft: [PUBLISH.md](PUBLISH.md), Google Play step 4), and paste
      `changelogs/<versionCode>.txt` as its release notes in Play Console.

## Releasing to testers

`tool/release.sh` builds both apps on the maintainer's Mac and uploads
them to TestFlight and Google Play Closed testing, along with the desktop
and web builds, with no stored store key:
setup and usage in [PUBLISH.md](PUBLISH.md).

## Uploading listing text with fastlane (optional)

```sh
fastlane deliver --skip_binary_upload --metadata_path store/app_store \
  --screenshots_path store/app_store/screenshots --app_identifier com.vteam.fpaint
fastlane supply --skip_upload_apk --skip_upload_aab --metadata_path store/google_play \
  --package_name com.vteam.fpaint --json_key <play-service-account.json>
```

## Toolchain notes

The Android build uses Gradle 9.5, Android Gradle Plugin 9.3.1 and Kotlin
2.4.20, which Flutter 3.50 requires (it refuses Gradle below 9.3.1).
