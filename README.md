# fPaint

## Free, Open-Source Raster Graphics Editor

**A community-driven Flutter app aiming to provide professional-grade drawing and painting tools that rival paid commercial software - completely free and open source.**

Built with Flutter for cross-platform excellence, fPaint empowers artists, designers, and creators with powerful raster graphics tools across iOS, Android, macOS, Windows, Linux, and Web from a single codebase.

## One codebase, two ways to use it

| | What you get | Start here |
| --- | --- | --- |
| **The app** | fPaint as a standalone painting app on all six Flutter platforms: Android, iOS, macOS, Windows, Linux and Web | [Get the app](#-get-the-app) |
| **The package** | The [`fpaint`](https://pub.dev/packages/fpaint) package on pub.dev: the same editor, embedded in your own Flutter app | [Use fPaint in your Flutter app](#-use-fpaint-in-your-flutter-app) |

The standalone app is built on the package's public library,
`package:fpaint/fpaint.dart`, so the app and every app embedding the package
run the same editor.

## 📱 Get the app

| Platform | How |
| --- | --- |
| Web | Open [paint.vteam.com](https://paint.vteam.com) in a browser |
| macOS | [fPaint-macos.zip](https://github.com/vteam-com/fPaint/releases/latest/download/fPaint-macos.zip): signed and notarized |
| Windows | [fPaint-windows.zip](https://github.com/vteam-com/fPaint/releases/latest/download/fPaint-windows.zip) |
| Linux | [fPaint-linux.tar.gz](https://github.com/vteam-com/fPaint/releases/latest/download/fPaint-linux.tar.gz): see [Linux desktop integration](#linux-desktop-integration) |
| iOS and iPadOS | Built and uploaded to TestFlight by the Store Release workflow, or [build it from source](#getting-started) |
| Android | Built and uploaded to Google Play by the Store Release workflow, or [build it from source](#getting-started) |

The desktop downloads come from the latest
[GitHub Release](https://github.com/vteam-com/fPaint/releases/latest) and
[update themselves](#auto-update).

## 📦 Use fPaint in your Flutter app

```sh
flutter pub add fpaint
```

Import `package:fpaint/fpaint.dart`, create the editor's controllers, and put
`MainScreen` inside their scopes:

```dart
import 'package:fpaint/fpaint.dart';

final AppPreferences preferences = AppPreferences();
final UndoProvider undo = UndoProvider();
final LayersProvider layers = LayersProvider(undoProvider: undo);

MaterialApp(
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  home: provideEditorControllerScopes(
    shell: ShellProvider(),
    preferences: preferences,
    app: AppProvider(preferences: preferences, layersProvider: layers),
    layers: layers,
    undo: undo,
    child: const MainScreen(),
  ),
);
```

[example/main.dart](example/main.dart) is a complete host app that owns and
disposes those controllers. From a clone of this repository, run it with
`flutter run -t example/main.dart`.

- **Included in the package:** the editor's icons, images and Inter font.
  Your app declares no assets or fonts for them.
- **Your app provides:** the five controllers and the `AppLocalizations`
  delegates (English, French and Spanish).
- **Optional:** `shortCutsForMainApp` adds the editor's keyboard shortcuts.
  The file helpers open documents (`openFileFromPath`, `readOraFileFromBytes`),
  render them (`renderCanvasImage`) and export them (`preparePngBytes`,
  `prepareOraBytes` and the other `prepare…Bytes` functions) from your own
  code.
- **Only in the standalone app:** opening files from the operating system
  (Finder, Explorer, the share sheet), draft recovery after a crash, desktop
  auto-update, and the Settings and Platforms pages. They live in
  [lib/main.dart](lib/main.dart).

Everything `package:fpaint/fpaint.dart` exports is the package's public API.
Releases follow [semantic versioning](https://semver.org) against it.

## 🎯 Our Mission

To create a **free alternative to expensive commercial graphics software** through community collaboration. We believe great tools should be accessible to everyone, and Flutter's cross-platform capabilities make this vision possible.

## ✨ Features

- **Professional Drawing Tools** - Advanced brushes, pressure sensitivity, and precision controls
- **Brushes & Effects** - A unified tool model: *everything is a brush, selection is a mask* — even effects arm as brushes. See [BRUSHES_AND_EFFECTS.md](BRUSHES_AND_EFFECTS.md)
- **Drawing Assists** - Stroke stabilizer, snap-to-shape on hold, and symmetry painting: mirror left/right, top/bottom, all four quadrants, or radial (kaleidoscope) around a guide you can move and rotate on the canvas
- **Ruler** - A straightedge on the canvas: drag it into place, swing it by either end (it clicks onto 15° steps), and any stroke you start beside it follows its edge, so a quick freehand line comes out perfectly straight
- **Layer Management** - Full layer system with blending modes, opacity, and organization
- **Selection Tools** - Magic Wand, lasso, rectangle, and advanced selection capabilities
- **Color Management** - Professional color picker with palettes, gradients, and color harmony
- **File Format Support** - PNG, JPEG, TIFF, WEBP, HEIC, OpenRaster (ORA), Photoshop (PSD, import), and more
- **Cross-Platform** - Consistent experience across all major platforms
- **Undo/Redo** - Robust history system for creative freedom
- **Responsive UI** - Optimized for touch, mouse, and stylus input

## 🚀 Join the Revolution

**This is more than an app - it's a movement.** We're building the future of free graphics software together. Whether you're a:

- **Flutter Developer** - Help us push the boundaries of what's possible with Flutter
- **Graphics Programmer** - Implement advanced algorithms and optimizations
- **UI/UX Designer** - Create intuitive interfaces that inspire creativity
- **Artist/Designer** - Provide feedback on tools and workflows
- **Tester** - Help ensure quality across all platforms
- **Documentation Writer** - Make our project accessible to newcomers

**Your contribution matters.** Every line of code, every bug report, every feature suggestion brings us closer to replacing paid commercial software with a truly free alternative.

## 💝 100% Free, No Ads, No Paywalls

Unlike commercial alternatives, fPaint will always remain completely free with:

- 🙅🏼 No ads or monetization
- 🙅🏼 No feature restrictions
- 🙅🏼 No premium tiers
- ✅ Full source code transparency
- ✅ Community-driven development
- ✅ Cross-platform availability

## 🗺️ Roadmap to Professional Graphics Software

We're building toward feature parity with commercial graphics editors. Current priorities include:

### Phase 1: Core Enhancement (Current)

- [x] Multi-layer system with blending modes
- [x] Advanced selection tools (Magic Wand, Lasso)
- [x] Professional color management
- [x] Multiple file format support
- [ ] **Advanced brush engines** (contributions needed!)
- [ ] **Text tool improvements** (contributions needed!)
- [ ] **Performance optimizations** (contributions needed!)

### Phase 2: Professional Features

- [ ] Non-destructive filters and effects
- [ ] Advanced typography and text-on-path
- [ ] CMYK color management
- [ ] Scripting/automation

**Your expertise in any of these areas would accelerate our progress tremendously!**

## Getting Started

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

    The repository root is both the app and the package: `flutter run` starts
    the standalone app ([lib/main.dart](lib/main.dart)), and
    `flutter run -t example/main.dart` starts the embedding example.

### Linux desktop integration

`flutter build linux` produces a portable bundle, and the same bundle is what the website offers for download. The first time that bundle's executable runs, it publishes the desktop entry and the icon it carries — `share/applications/com.vteam.fpaint.desktop` and `share/icons/hicolor/512x512/apps/com.vteam.fpaint.png` — into the user's data directory (`$XDG_DATA_HOME`, usually `~/.local/share`), with `Exec` aimed at the directory the application runs from. That is what lets a desktop environment draw fPaint's icon and name in the task bar, the window switcher and the window frame, and start the bundle from the application menu; on Wayland it is the only way, since an application cannot set its own window icon there. The entry is refreshed whenever the bundle moves, a desktop entry installed system-wide is left in charge, and `FPAINT_SKIP_DESKTOP_INTEGRATION=1` turns the publishing off for packagers that ship their own entry.

## Testing

```bash
flutter test      # unit and widget tests, including the end-to-end scenario
tool/check.sh     # the full quality gate: fCheck at 100%, format, analyze,
                  # tests and a coverage floor
```

`tool/check.sh` must pass with a clean report before a change is done.

### The painting scenario

[test/painting_scenario_test.dart](test/painting_scenario_test.dart) paints
*Alpenglow*, an alpine lake at sunset, end to end through the real UI, with
human-like taps, strokes and gestures. It is both the visual regression check
(a person reviews `test/output/final.*`) and the product demo:
`test/output/unit_test_video.mp4` replays every interaction, and the web
deploy publishes it at [paint.vteam.com/info](https://paint.vteam.com/info/).
Its helpers live in [test/helpers/](test/helpers/).

### The embedding contract

[test/example_embedding_test.dart](test/example_embedding_test.dart) mounts
[example/main.dart](example/main.dart), a host app that uses only
`package:fpaint/fpaint.dart`, and checks that the editor comes up. It fails if
the public library stops being enough to embed the editor.

## Usage

1. Launch the app
2. Choose your preferred brush size and color
3. Start drawing on the canvas
4. Use the SidePanel to:
   - Change colors
   - Adjust brush size
   - Use advanced selection tools such as Magic Wand selection
   - Manage layers efficiently
   - Undo/Redo actions
   - Clear the canvas
   - Save your artwork

## Contributing

### Code Principles: DRY & SOLID

We follow the **DRY** (Don't Repeat Yourself) principle—avoid code duplication by extracting reusable logic into functions, classes, or constants.

We also adhere to the **SOLID** principles:

- Single Responsibility: Each class/module should have one responsibility.
- Open/Closed: Code should be open for extension, closed for modification.
- Liskov Substitution: Subtypes must be substitutable for their base types.
- Interface Segregation: Prefer many small, specific interfaces over large, general ones.
- Dependency Inversion: Depend on abstractions, not concretions.

### One codebase, two products

A change under `lib/` reaches both the standalone app and every app that embeds the package. It must
keep the editor working when embedded, keep all six platforms building, and treat any change to what
`lib/fpaint.dart` exports as a change to the public API.

We welcome contributions! Please see our [Contributing Guide](CONTRIBUTING.md) for details on how to get started.

## CI/CD Pipeline

| Workflow      | File                                                  | Trigger                                  |
| ------------- | ----------------------------------------------------- | ---------------------------------------- |
| CI            | `.github/workflows/ci.yml`                            | Push/PR to `main` or `develop`           |
| Deploy (web)  | `.github/workflows/firebase-hosting-merge.yml`        | After CI succeeds on `main`              |
| PR Preview    | `.github/workflows/firebase-hosting-pull-request.yml` | Pull requests                            |
| Release       | `.github/workflows/release.yml`                       | A `vX.Y.Z` tag, or manual (test build)   |

Every push to `main` runs CI and, when it passes, redeploys the web app to
[paint.vteam.com](https://paint.vteam.com). Desktop builds are only made by a release.

The web app is built with `flutter build web --wasm`. Browsers that support WebAssembly garbage
collection run it as WebAssembly; the others load the JavaScript build that ships alongside.
`firebase.json` serves every page cross-origin isolated (`Cross-Origin-Opener-Policy: same-origin`,
`Cross-Origin-Embedder-Policy: require-corp`), which lets the WebAssembly renderer use threads. So a
page on the site can embed a cross-origin resource only if that resource sends CORS or
`Cross-Origin-Resource-Policy` headers.

### Releasing

```sh
tool/release.sh patch   # or minor, major, or an exact X.Y.Z
```

One release ships both products: the `fpaint` package to pub.dev and the standalone app's desktop
builds to GitHub Releases. The script, run on a clean, up-to-date `main`:

1. Checks that pub.dev doesn't have the new version yet and that `flutter pub publish --dry-run`
   passes with no warnings. A pub.dev version can never be replaced or deleted.
2. Bumps `version:` in `pubspec.yaml` (the build number goes up by one).
3. Writes a `CHANGELOG.md` entry with one line per commit since the last release, shows it, and lets you
   edit it (`e`) before you confirm (`y`).
4. Runs `tool/check.sh`, then commits `Release vX.Y.Z`, tags it, and pushes both.
5. Publishes the package to [pub.dev](https://pub.dev/packages/fpaint). This needs a `dart pub login`
   as an uploader of `fpaint`.

The tag starts **Release**, which runs CI, builds macOS, Windows and Linux, and publishes them as the
latest GitHub Release, with the changelog entry as release notes. Older releases are deleted, but their tags are kept.
Every push to `main` already redeploys the web app.

The iOS and Android builds go to testers separately, from the maintainer's Mac:

```sh
tool/store_release.sh   # TestFlight and Google Play Closed testing; --only ios|android for one
```

It keeps the version name, raises the build number, runs `tool/check.sh`, builds both apps, commits and tags
`vX.Y.Z+N` (a tag that doesn't start **Release**), pushes, and uploads. Setup and details:
[store/PUBLISH.md](store/PUBLISH.md).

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

## Code of Conduct

Please read our [Code of Conduct](CODE_OF_CONDUCT.md) before contributing.

## Security

If you discover a security vulnerability, please see our [Security Policy](SECURITY.md).

## License

This project is licensed under the **MIT** License - see the [LICENSE](LICENSE) file for details.

## Screenshots

[![fPaint painting an alpine lake at sunset — click to watch the session](test/output/unit_test_video_poster.png)](https://paint.vteam.com/info/)

▶️ **[Watch fPaint paint this scene](https://paint.vteam.com/info/)**, recorded by our end-to-end test.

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

Please contribute and report issues on the GitHub repository.
<https://github.com/vteam-com/fPaint>
