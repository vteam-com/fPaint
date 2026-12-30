# AGENTS

## Project Shape: One Codebase, Two Products

This repository is both of these at once, and every change must keep both
working:

1. **The `fpaint` package on pub.dev.** Flutter apps add it
   (`flutter pub add fpaint`) and embed the editor. Its public API is exactly
   what [lib/fpaint.dart](lib/fpaint.dart) exports.
   [example/main.dart](example/main.dart) is the embedding sample pub.dev
   shows, and `test/example_embedding_test.dart` keeps it working.
2. **The standalone fPaint app** on all six Flutter platforms: Android, iOS,
   macOS, Windows, Linux and Web. It is [lib/main.dart](lib/main.dart) plus
   the `android/`, `ios/`, `macos/`, `windows/`, `linux/` and `web/` runners.

Rules:

- **The app is built on the package.** `lib/main.dart` imports
  `package:fpaint/fpaint.dart` like any host app. App-only wiring stays in
  `lib/main.dart` and the controllers it creates: the platform channels (file
  open, quit, Edit menu), the file-open queue, draft recovery, desktop
  auto-update, the Settings and Platforms routes, and `registerAppFont`.
- **Editor code must work embedded.** Code reachable from `lib/fpaint.dart`
  never reads the `mainApp` global and never requires an app-only scope. Look
  up optional controllers with `maybeOf`, as `UpdateButton` does with
  `AppUpdateController`. Hosts insert the editor's scopes below their own
  navigator, so routes, dialogs and overlays can sit above those scopes: pass
  controllers in, or re-provide them with `reprovideEditorControllerScopes`.
- **Assets resolve the same both ways.** Assets live under `lib/assets/` and
  are declared with the `packages/fpaint/` prefix. Load them with
  `package: appAssetsPackage` and set text in `appFontFamily`, never by a bare
  `assets/...` key or the plain `Inter` family name.
- **`lib/fpaint.dart` is the public API.** Export only what hosts need (use
  `show` for single symbols). Removing or renaming an export, or changing the
  signature of an exported member, breaks host apps and needs a major version.
- **All six platforms keep building, and the web build stays
  WebAssembly-compatible.** Code reachable from `lib/fpaint.dart` or
  `lib/main.dart` never imports `dart:io`, `dart:isolate` or `dart:html`
  directly: those imports go in an `_io.dart` file, chosen by a facade's
  `if (dart.library.js_interop)` conditional export with an `_web.dart`
  counterpart (see `worker_isolate.dart`, `local_file.dart`,
  `zlib_deflate.dart`, `platform_updater.dart`, `file_drop_target.dart`).
  Test `dart.library.js_interop`, never `dart.library.html`, which is false
  in a WebAssembly build. Use `defaultTargetPlatform` rather than `Platform`
  for platform checks. `test/wasm_compatibility_test.dart` enforces this; it
  guards pub.dev's WebAssembly check, worth 10 pub points. A new plugin
  dependency must support all six platforms, or stay behind such a facade.
- **The package's dependencies resolve inside every host app.** After changing
  `pubspec.yaml`, run `flutter pub publish --dry-run`: `tool/release.sh` stops
  on any warning, and a published version can never be replaced.
- **`.pubignore` decides what pub.dev ships.** It is a full copy of
  `.gitignore` followed by package-only exclusions, because pub reads it
  instead of `.gitignore`. When you change `.gitignore`, change `.pubignore`
  too. The platform runners, store listings, tooling and these agent documents
  stay out of the package; `lib/`, `example/`, `README.md`, `CHANGELOG.md` and
  `LICENSE` go in.
- **`README.md` is also the pub.dev page.** Write it for both audiences:
  people who use the app, and developers who embed the package.

## Coding Rules

- Use `const` for all compile-time constants and whenever possible for objects, collections, and constructors.
- Always use explicit, strong type annotations for variables, parameters, and return types. Avoid `var` and `dynamic` unless strictly necessary.

- Apply the DRY principle (Don't Repeat Yourself): Avoid code duplication by extracting reusable logic into functions, classes, or constants.
- Follow SOLID principles:
  - Single Responsibility: Each class/module should have one responsibility.
  - Open/Closed: Code should be open for extension, closed for modification.
  - Liskov Substitution: Subtypes must be substitutable for their base types.
  - Interface Segregation: Prefer many small, specific interfaces over large, general ones.
  - Dependency Inversion: Depend on abstractions, not concretions.

- Never introduce new magic numbers in code.
- Use named constants in `lib/constants/constants.dart` (or the most relevant domain constants file, e.g. `lib/files/tiff_constants.dart`, `lib/files/psd_constants.dart`, `lib/helpers/shortcuts_constants.dart`) instead of inline numeric literals.
- If a numeric literal appears only once, still define a clearly named constant for it when it affects behavior, style, layout, timing, opacity, sizing, or thresholds.
- Before finalizing changes, scan modified files for inline numeric literals and replace them with constants.
- Never introduce new hardcoded strings in executable code.
- Every user-facing string must be localized through Flutter l10n (`AppLocalizations`) unless there is a technical reason not to localize.
- Non-user-facing tokens (e.g., protocol values, file format identifiers, action IDs, binding/runtime markers) must be declared as named `const String` values, not inline literals.

## Version Control

- **Never commit.** Do not run `git commit`, `git push`, `git tag`, or stage
  changes for a commit, and do not offer to. Committing is always the
  developer's action, so that every change is reviewed by a human before it
  enters history.
- Instead, when the work is done, leave the changes in the working tree and
  **suggest a commit message** for the developer to use or edit.
- Distinguish feature changes from generated churn in that suggestion:
  `coverage/`, `fcheck_*.svg`, and `test/output/` are usually touched only by
  running the checks.

## Tool Design: Brushes & Effects

- Every pixel-changing tool lives in one **Brush** section and is used the same
  way — pick it, then paint. **Effects are brushes too**: tapping one arms it as
  a brush (size + strength) and you paint it on. In the panel an effect is a
  brush only; whole-layer/selection apply lives on the on-canvas selection
  overlay, not the panel. Selection is an orthogonal modifier that clips any
  tool and gates none.
- Do not add a separate section, an "effect mode" toggle, or a whole-region
  "Apply" button to the panel, and do not make one capability selectable in two
  places.
- **Read [BRUSHES_AND_EFFECTS.md](BRUSHES_AND_EFFECTS.md) before adding, moving,
  or renaming any tool or effect.** It is the canonical spec and holds the full
  invariants (one active tool at a time, region-bounded painting, and the
  bipolar-effect no-op commit guard — a strength-0 effect returns the same image
  instance, so any commit that disposes its source must check
  `identical(processed, source)` before drawing).

## UX and Icons: As an Apple Designer Would

- Design every control, icon, dialog, menu and gesture as an Apple designer
  would, on all six platforms. When a choice is open, ask what Apple's own apps
  do and follow that.
- **Icons:** use the picture Apple's apps use for the action, one meaning for
  each icon, in the one style of the set. Draw it for fPaint: never copy or trace
  SF Symbols, which Apple licenses for its own platforms only, and don't add
  Material icons.
- **Controls:** large enough for a finger, readable, and named for screen
  readers. Offer undo rather than asking first, name the button that finishes
  after what it does, and use haptics sparingly.
- **The canvas comes first.** Controls stay out of its way.
- **Read [UX.md](UX.md) before changing a layout, a control size, a dialog, a
  color, an icon or a haptic.** It holds the sizes, colors and decisions already
  made, and where it is more specific than this section, it wins.

## Quality Gate

- After any code change, `tool/check.sh` must pass with a clean report before the work is considered complete.
- Fix all flagged issues (documentation, hardcoded strings, magic numbers, lint warnings) before finishing.

## Testing Rules

- When a test performs a tap (via `tapLikeHuman`, `tapByKey`, or `tapByTooltip`), a red target overlay must be drawn at the tap position and the frame saved to the video when a `UnitTestVideoRecorder` is active.
- Any new tap helper must call `UnitTestVideoRecorder.captureAfterInteraction(tester)` after performing the tap and recording the interaction.
- Before each tap or gesture in a test helper, capture a video frame with `UnitTestVideoRecorder.captureAfterInteraction(tester)` so the state before the interaction is visible in the recorded video.
