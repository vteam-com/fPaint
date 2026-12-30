# fPaint

**A free, open-source painting app for every platform, and a Flutter package
that puts the same editor inside your own app.**

[![pub package](https://img.shields.io/pub/v/fpaint.svg)](https://pub.dev/packages/fpaint) [![CI](https://github.com/vteam-com/fPaint/actions/workflows/ci.yml/badge.svg)](https://github.com/vteam-com/fPaint/actions/workflows/ci.yml) [![License: MIT](https://img.shields.io/badge/license-MIT-blue.svg)](LICENSE)

[![fPaint with its layers and brushes, showing an alpine lake at sunset painted in the app. Click to watch it being painted.](test/output/unit_test_video_poster.png)](https://paint.vteam.com/info/)

**[Open it in your browser](https://paint.vteam.com)** · **[Watch this scene being painted](https://paint.vteam.com/info/)** · [Download for desktop](#-get-the-app)

## One editor, two ways to use it

| | 🎨 **The fPaint app** | 📦 **The `fpaint` package** |
| --- | --- | --- |
| **For** | Artists and anyone who wants to draw | Flutter developers |
| **What it is** | A complete painting app: open it and paint | The same editor, as a widget you embed in your own app |
| **Platforms** | Android, iOS, macOS, Windows, Linux and Web | Any Flutter app, on the same six platforms |
| **Start** | [Get the app](#-get-the-app) | `flutter pub add fpaint`, then [embed it](#-embed-fpaint-in-your-flutter-app) |

The app is built on the package: it imports `package:fpaint/fpaint.dart` like
any host app, so both run the same editor.

## ✨ Features

![Six fPaint features: the brush library, the layer menu, the color wheel, radial symmetry guides, the ruler, and the effects menu on a selection](docs/readme/features.png)

- **Brushes:** pencil, brush, smudge and eraser, with pen pressure and a
  library of line, sketching and inking styles. Save your own brushes, and every
  tool remembers its size.
- **Effects you paint on:** blur, sharpen, brightness, contrast, saturation,
  hue, noise, pixelate, shadow and vignette. Or apply one to a whole selection.
- **Drawing assists:** stroke stabilizer, snap-to-shape on hold, symmetry and
  a ruler.
- **Layers:** blend modes, opacity, lock, hide, rename and merge. Lock a
  layer's transparency to recolor it, or clip a layer to the one below to shade
  it.
- **Selections:** rectangle, circle, lasso and magic wand. Then move, scale,
  rotate, flip, copy or cut.
- **Colors:** pick them with a wheel, sliders or an eyedropper, and keep your
  own palettes, made by hand or from any picture. Float a reference picture
  beside your canvas and pick colors straight from it.
- **Fills, shapes and text:** solid, linear and radial gradient fills, lines,
  rectangles, circles and text. Fills close the gaps in your line art and reach
  under its soft edges.
- **Touch, mouse and pen:** pinch, pan and rotate the view, tap two fingers to
  undo, and open a quick menu with a long press or a right-click.
- **Fits any screen:** the layout follows the space it has, from a phone in
  either orientation to a wide desktop window, and controls size themselves
  for a mouse, touch or a pen. Once you draw with a pen, fingers move the
  view.
- **Files:** open and save layered ORA and TIFF, plus PNG, JPEG, WEBP and HEIC
  (HEIC saving on macOS). Import Photoshop PSD files.

**Free, with no ads, no paywall and no account.** MIT licensed and built in
the open.

Every feature is listed in [FEATURES.MD](FEATURES.MD), and
[BRUSHES_AND_EFFECTS.md](BRUSHES_AND_EFFECTS.md) explains how the tools fit
together.

## 🎨 Get the app

| Platform | How |
| --- | --- |
| Web | Open [paint.vteam.com](https://paint.vteam.com) in a browser |
| macOS | [fPaint-macos.zip](https://github.com/vteam-com/fPaint/releases/latest/download/fPaint-macos.zip) (signed and notarized), or Homebrew (below) |
| Windows | [fPaint-windows.zip](https://github.com/vteam-com/fPaint/releases/latest/download/fPaint-windows.zip) |
| Linux | [fPaint-linux.tar.gz](https://github.com/vteam-com/fPaint/releases/latest/download/fPaint-linux.tar.gz), or the one-line install (below) |
| iOS, iPadOS and Android | In testing on TestFlight and Google Play. Until then, [build it from source](DEVELOPMENT.md#build-from-source) |

### Install from a terminal

On Ubuntu and other Linux desktops:

```sh
curl -fsSL https://raw.githubusercontent.com/vteam-com/fPaint/main/tool/install-linux.sh | sh
```

That installs the bundle under `~/.local/share/fpaint`, links `fpaint` into
`~/.local/bin`, and adds fPaint with its icon to the application menu. The
bundle [updates itself](DEVELOPMENT.md#auto-update). To uninstall, keeping
documents and preferences:

```sh
curl -fsSL https://raw.githubusercontent.com/vteam-com/fPaint/main/tool/install-linux.sh | sh -s -- --uninstall
```

On macOS with [Homebrew](https://brew.sh):

```sh
brew tap vteam-com/fpaint https://github.com/vteam-com/fPaint
brew install --cask vteam-com/fpaint/fpaint
```

The desktop downloads come from the latest
[GitHub Release](https://github.com/vteam-com/fPaint/releases/latest) and
[update themselves](DEVELOPMENT.md#auto-update).

## 📦 Embed fPaint in your Flutter app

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
- **Sized by its pane, not the screen:** the editor lays itself out for the
  space your app gives it, so it fits a sidebar as well as a full window. See
  [UX.md](UX.md).
- **Your app provides:** the five controllers and the `AppLocalizations`
  delegates (English, French and Spanish).
- **Optional:** `shortCutsForMainApp` adds the editor's keyboard shortcuts.
  The file helpers open documents (`openFileFromPath`, `readOraFileFromBytes`),
  render them (`renderCanvasImage`) and export them (`preparePngBytes`,
  `prepareOraBytes` and the other `prepare…Bytes` functions) from your own
  code.
- **Only in the standalone app:** opening files from the operating system
  (Finder, Explorer, the share sheet), the document's path in the desktop
  title bar, draft recovery after a crash, desktop auto-update, and the
  Settings and Platforms pages. They live in
  [lib/main.dart](lib/main.dart).

Everything `package:fpaint/fpaint.dart` exports is the package's public API.
Releases follow [semantic versioning](https://semver.org) against it.

## 🤝 Contributing

fPaint aims to be a free alternative to commercial painting software. Code,
testing on your platform, bug reports, design feedback and documentation all
help. Brush engines, the text tool and performance on large canvases need help
the most.

```sh
git clone https://github.com/vteam-com/fPaint.git
cd fPaint
flutter pub get
flutter run -d chrome              # the app (or macos, windows, linux, a device)
flutter run -t example/main.dart   # the embedding example
```

- [CONTRIBUTING.md](CONTRIBUTING.md): report a bug, suggest a feature, open a
  pull request, and see the roadmap.
- [DEVELOPMENT.md](DEVELOPMENT.md): build from source, tests and the quality
  gate, CI, releases, and the file formats.
- [Code of Conduct](CODE_OF_CONDUCT.md) · [Security policy](SECURITY.md)

## License

MIT. See [LICENSE](LICENSE).
