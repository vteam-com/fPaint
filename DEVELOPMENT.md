# Developing fPaint

How to build, test and release fPaint. For what fPaint is and how to embed
it, see the [README](README.md); for how to contribute, see
[CONTRIBUTING.md](CONTRIBUTING.md).

The repository root is both the standalone app and the `fpaint` package:
`flutter run` starts the app ([lib/main.dart](lib/main.dart)), and
`flutter run -t example/main.dart` starts the embedding example.

## Build from source

### Prerequisites

- Flutter SDK 3.50 or higher, with Dart 3.14 or higher (the `environment` in
  [pubspec.yaml](pubspec.yaml))
- Edit on macOS, Windows, or Linux. Each platform builds on its own host:
  macOS and iOS on a Mac with Xcode, Windows on Windows with Visual Studio,
  Linux on Linux with the GTK development libraries. Android and Web build on
  any of them.
- IDE: VS Code or Android Studio
- iOS Simulator / Android Emulator (for mobile development)

### Installation

1. Clone the repository

    ```bash
    git clone https://github.com/vteam-com/fPaint.git
    ```

2. Navigate to the project directory

    ```bash
    cd fPaint
    ```

3. Install dependencies

    ```bash
    flutter pub get
    ```

4. Run the app

    ```bash
    flutter run -d chrome     # Web
    flutter run -d macos      # macOS, on a Mac
    flutter run -d windows    # Windows, on Windows
    flutter run -d linux      # Linux, on Linux
    flutter run -d <device>   # iOS or Android: `flutter devices` lists them
    ```

### Linux desktop integration

`flutter build linux` produces a portable bundle, and the same bundle is what the website offers for download. The first time that bundle's executable runs, it publishes the desktop entry and the icon it carries — `share/applications/com.vteam.fpaint.desktop` and `share/icons/hicolor/512x512/apps/com.vteam.fpaint.png` — into the user's data directory (`$XDG_DATA_HOME`, usually `~/.local/share`), with `Exec` aimed at the directory the application runs from. That is what lets a desktop environment draw fPaint's icon and name in the task bar, the window switcher and the window frame, and start the bundle from the application menu; on Wayland it is the only way, since an application cannot set its own window icon there. The entry is refreshed whenever the bundle moves, a desktop entry installed system-wide is left in charge, and `FPAINT_SKIP_DESKTOP_INTEGRATION=1` turns the publishing off for packagers that ship their own entry.

For a one-line user install, `tool/install-linux.sh` downloads the release tarball and installs the bundle in `${XDG_DATA_HOME:-$HOME/.local/share}/fpaint`, links `fpaint` into `~/.local/bin`, and writes the desktop entry and icon into the user's data directory with the same absolute `Exec=` and `Icon=` paths the runner publishes. The README pipes it to `sh`; it also takes `--version vX.Y.Z` for a specific release and `--uninstall` (which keeps documents and preferences in `$XDG_DATA_HOME/com.vteam.fpaint`). `FPAINT_INSTALL_DIR`, `FPAINT_BIN_DIR` and `FPAINT_ARCHIVE` override the install directory, launcher directory and input tarball, which is how it is tested without downloading.

### Homebrew

`Casks/fpaint.rb` installs the notarized macOS build. Tap this repository with its URL, since it is not named `homebrew-fpaint`, then install the fully qualified cask:

```sh
brew tap vteam-com/fpaint https://github.com/vteam-com/fPaint
brew install --cask vteam-com/fpaint/fpaint
```

The cask tracks `releases/latest/download/fPaint-macos.zip` with `version :latest` and `sha256 :no_check`, so a new release needs no edit to the cask. The app updates itself in place; `brew upgrade --cask --greedy fpaint` re-fetches the latest build when wanted. The cask declares macOS 12 Monterey or later, matching `MACOSX_DEPLOYMENT_TARGET` in the Xcode project.

## Testing

```bash
tool/test.sh      # every test, including the end-to-end scenario
flutter test      # the same tests, each file in its own process: slower, as CI does
tool/check.sh     # the full quality gate: fCheck at 100%, format, analyze,
                  # tests and a coverage floor
```

`tool/test.sh` runs most test files a few dozen to a process, which saves
compiling and starting each one separately. So a test must clean up the global
state it changes, and prepare its own in `setUp`, not at the top of `main`.
State the app itself keeps for the life of the process is reset between files by
[test/helpers/shared_test_state.dart](test/helpers/shared_test_state.dart).

`tool/check.sh` must pass with a clean report before a change is done.

### The painting scenario

[test/painting_scenario_test.dart](test/painting_scenario_test.dart) paints
*Alpenglow*, an alpine lake at sunset, end to end through the real UI, with
human-like taps, strokes and gestures. It is both the visual regression check
(a person reviews `test/output/final.*`) and the product demo:
`test/output/unit_test_video.mp4` replays every interaction, and the web
deploy publishes it at [paint.vteam.com/info](https://paint.vteam.com/info/).
Its last frame, `test/output/unit_test_video_poster.png`, is the README's
screenshot. Its helpers live in [test/helpers/](test/helpers/).

### The embedding contract

[test/example_embedding_test.dart](test/example_embedding_test.dart) mounts
[example/main.dart](example/main.dart), a host app that uses only
`package:fpaint/fpaint.dart`, and checks that the editor comes up. It fails if
the public library stops being enough to embed the editor.

## CI/CD Pipeline

| Workflow      | File                                                  | Trigger                                  |
| ------------- | ----------------------------------------------------- | ---------------------------------------- |
| CI            | `.github/workflows/ci.yml`                            | Push/PR to `main` or `develop`           |
| Deploy (web)  | `.github/workflows/firebase-hosting-merge.yml`        | After CI succeeds on `main`              |
| PR Preview    | `.github/workflows/firebase-hosting-pull-request.yml` | Pull requests                            |
| Release       | `.github/workflows/release.yml`                       | `tool/release.sh`, or manual on a branch |

Every push to `main` runs CI and, when it passes, redeploys the web app to
[paint.vteam.com](https://paint.vteam.com). Desktop builds are only made by a release.

The web app is built with `flutter build web --wasm`. Browsers that support WebAssembly garbage
collection run it as WebAssembly; the others load the JavaScript build that ships alongside.
`firebase.json` serves every page cross-origin isolated (`Cross-Origin-Opener-Policy: same-origin`,
`Cross-Origin-Embedder-Policy: require-corp`), which lets the WebAssembly renderer use threads. So a
page on the site can embed a cross-origin resource only if that resource sends CORS or
`Cross-Origin-Resource-Policy` headers.

## Releasing

One command releases every platform, from the maintainer's Mac, on a clean, up-to-date `main`:

```sh
tool/release.sh build   # a test build: try a fix or a new UI on every platform, fast
tool/release.sh patch   # a new version; or minor, major, or an exact X.Y.Z
```

|                | `build`: 2.4.1+10 → 2.4.1+11                           | `patch`: 2.4.1+10 → 2.4.2+11                       |
| -------------- | ------------------------------------------------------ | -------------------------------------------------- |
| iOS            | TestFlight                                             | TestFlight                                         |
| Android        | Google Play Closed testing                             | Google Play Closed testing                         |
| Desktop        | A GitHub pre-release, never offered to installed apps  | The latest GitHub Release, offered to running apps |
| Web            | [paint.vteam.com](https://paint.vteam.com), after CI   | The same                                           |
| pub.dev        | The `fpaint` package                                   | The same                                           |
| `CHANGELOG.md` | One line per commit since the last entry               | The same                                           |
| Checks         | `tool/check.sh`                                        | The same                                           |

The web app and the package have no test channel: any push to `main` that passes CI goes live, and a test
build on pub.dev (`2.4.1+11`) becomes the latest version that apps using `fpaint` resolve to.

Use `build` while iterating. Apple fully reviews only the first build of a version name for TestFlight's
external testers, so later builds of the same name usually reach them sooner. Internal testers never wait
for a review. `--only` ships a comma-separated subset of `android`, `ios`, `desktop` and `package`; a new
version always includes desktop and the package. A test build without the package runs only `flutter analyze`
(CI runs the tests after the push) and adds no changelog entry: the next entry lists its commits.

The script:

1. Checks the repository, and the credentials of every destination. It also checks that
   pub.dev doesn't have the version yet and that `flutter pub publish --dry-run` passes with no warnings. A pub.dev
   version can never be replaced or deleted.
2. Shows the version and where it goes, and asks once. It also shows the changelog entry,
   which you can edit (`e`).
3. Raises the version and build number, runs the checks, and builds the Android and iOS apps. Until here,
   a failure puts every file back.
4. Commits, tags (`vX.Y.Z+N` for a test build, `vX.Y.Z` for a version) and pushes.
5. Starts the desktop builds, publishes the package, and uploads to the stores. Every destination is tried
   even if another fails, and the summary says how to retry.

The desktop builds are made by the **Release** workflow, once CI passes on the release commit. A version
replaces all older GitHub Releases, and a test build only older pre-releases; tags are kept.
The stores' one-time setup is in [store/PUBLISH.md](store/PUBLISH.md). pub.dev needs a `dart pub login` as an
uploader of `fpaint`, and desktop test builds a logged-in `gh`.

| Asset                 | Contents                                    |
| --------------------- | ------------------------------------------- |
| `fPaint-macos.zip`    | `fPaint.app`, Developer ID signed, notarized |
| `fPaint-windows.zip`  | The Windows runner folder                   |
| `fPaint-linux.tar.gz` | The Linux `bundle` folder                   |

Download links always point at `https://github.com/vteam-com/fPaint/releases/latest/download/<asset>`.
The old `paint.vteam.com/downloads/flutter-*-app.zip` URLs redirect there.

### Auto-update

Desktop builds published by the Release workflow check GitHub for a newer release shortly after launch and
every few hours. When one exists, a download button appears in the top bar. Clicking it asks about
unsaved changes, downloads the build, quits, swaps the new version in, and restarts.
Only those builds update themselves: the workflow builds with `--dart-define=FPAINT_UPDATE_CHANNEL=github`.
Local, App Store, Play Store and web builds never do.

The About box shows the version and build number and offers **Check for Updates**; the macOS app menu has the
same command. Builds that update themselves check GitHub at once and can install what they find. Other builds
open where their newer versions are: the App Store, Google Play, or the latest GitHub release. The web app
always serves the latest version, so it offers no check.

### Menus

`MainMenuCommand` ([lib/models/menu_model.dart](lib/models/menu_model.dart)) names every menu command, and
`runMainMenuCommand` runs it for the in-app menu, the Save and Open shortcuts and the macOS menu bar. A native
menu item uses the `appMenuCommand:` action and carries the command's name as its identifier in `MainMenu.xib`.

The GitHub macOS build runs outside the App Sandbox (`macos/Runner/DeveloperID.entitlements`) so it can
replace its own bundle. Store builds keep `Release.entitlements`.

### Release secrets

Set these in the repository's Actions secrets (Settings → Secrets and variables → Actions):

| Secret                         | Value                                                                           |
| ------------------------------ | ------------------------------------------------------------------------------- |
| `MACOS_CERTIFICATE`            | Base64 of the Developer ID Application certificate `.p12` (`base64 -i cert.p12`) |
| `MACOS_CERTIFICATE_PASSWORD`   | The `.p12` export password                                                      |
| `APPLE_API_KEY`                | Contents of the App Store Connect API key `.p8` (notarization)                  |
| `APPLE_API_KEY_ID`             | That key's ID                                                                   |
| `APPLE_API_ISSUER_ID`          | The issuer ID (UUID) of a Team API key; leave unset for an Individual key       |

## README images

The README's screenshot is the painting scenario's last frame, so every test
run refreshes it. [docs/readme/features.png](docs/readme/features.png) is
cropped from frames of `test/output/unit_test_video.mp4` and from the store
screenshots under [store/](store/). Update it by hand when the UI it shows
changes.

pub.dev shows the README too. It loads images from the GitHub repository, not
from the package, so `docs/` stays out of the package (see `.pubignore`).

## The OpenRaster (ORA) file format

```xml
<?xml version="1.0" encoding="UTF-8"?>
<image xmlns:drawpile="http://paint.vteam.com/"
    xmlns:mypaint="http://mypaint.org/ns/openraster" w="800" h="800" version="0.0.6" xres="72" yres="72" drawpile:framerate="24">
    <stack>
        <layer src="data/layer-0103.png" x="134" y="91" opacity="1.0000" name="birds"/>
        <layer src="data/layer-0100.png" y="268" opacity="1.0000" name="Cloud"/>
        <layer src="data/layer-0101.png" y="579" opacity="1.0000" name="Dirt"/>
        <layer src="data/layer-0102.png" opacity="1.0000" name="sky"/>
        <layer name="Background" src="data/background.png" mypaint:background-tile="data/background-tile.png"/>
    </stack>
</image>
```

## Graph Dependencies

These diagrams are generated by [fCheck](https://pub.dev/packages/fcheck) on every run of `tool/check.sh`.

### Packages

![Package dependencies](fcheck_packages.svg)

### Folders

![Folder dependencies](fcheck_folders.svg)

### Files

![File dependencies](fcheck_files.svg)

### Lines of code

![Lines of code](fcheck_loc.svg)

To regenerate them on their own, run:

```bash
dart pub global activate fcheck
dart pub global run fcheck --svg
```
