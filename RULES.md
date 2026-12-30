# Rules

## Project shape: one codebase, two products

fPaint is both the `fpaint` package on pub.dev, which Flutter apps embed, and
the standalone fPaint app on Android, iOS, macOS, Windows, Linux and Web. The
app (`lib/main.dart`) is built on the package's public library
(`lib/fpaint.dart`). Every change keeps both working:

- Editor code works embedded: no `mainApp` global, no app-only scopes, and
  assets loaded with `package: appAssetsPackage`.
- What `lib/fpaint.dart` exports is the public API; breaking it needs a major
  version.
- All six platforms keep building, and the web build stays
  WebAssembly-compatible: `dart:io` and `dart:isolate` code goes in an
  `_io.dart` file behind an `if (dart.library.js_interop)` conditional
  (`test/wasm_compatibility_test.dart` enforces it).

The full list is in [AGENTS.md](AGENTS.md#project-shape-one-codebase-two-products).

## Code

- fCheck shall always score 100%.
- When adding or fixing code, make sure there is a test for that change.
  - Apply the DRY principle (Don't Repeat Yourself): Avoid code duplication by extracting reusable logic into functions, classes, or constants.
  - Use `const` for all compile-time constants and whenever possible for objects, collections, and constructors.
  - Always use explicit, strong type annotations for variables, parameters, and return types. Avoid `var` and `dynamic` unless strictly necessary.
  - Follow SOLID principles:
    - Single Responsibility: Each class/module should have one responsibility.
    - Open/Closed: Code should be open for extension, closed for modification.
    - Liskov Substitution: Subtypes must be substitutable for their base types.
    - Interface Segregation: Prefer many small, specific interfaces over large, general ones.
    - Dependency Inversion: Depend on abstractions, not concretions.
- Make sure the tests are passing.
- Do not regress code coverage; improving it is encouraged.

## Version control

- **Never commit.** Do not run `git commit`, `git push`, `git tag`, or stage
  changes for a commit, and do not offer to. Committing is always the developer's
  action, so that every change is reviewed by a human before it enters history.
- Instead, when the work is done, leave the changes in the working tree and
  **suggest a commit message** for the developer to use or edit.
- Also leave generated artifacts out of the suggestion's scope when they were
  only touched by running the checks (`coverage/`, `fcheck_*.svg`,
  `test/output/`) — say which files are feature changes and which are churn.

## Tool design: Brushes & Effects

Every pixel-changing tool lives in one **Brush** section and is used the same
way — pick it, then paint. **Effects are brushes too**: tapping one arms it as a
brush (size + strength) and you paint it on. In the panel an effect is a brush
only — no whole-region "Apply" button; whole-layer/selection apply lives on the
on-canvas selection overlay. Selection is an orthogonal modifier that clips any
tool and gates none. Do not add a separate section or mode toggle, and do not
make one capability selectable in two places.

**Read [BRUSHES_AND_EFFECTS.md](BRUSHES_AND_EFFECTS.md) before adding, moving,
or renaming any tool or effect** — it holds the full invariants (one active
tool at a time, bipolar-effect no-op commit guard, region-bounded painting,
etc.).

## Platform UX

- The layout follows the editor's own size, control sizes follow the input, and
  pen-only drawing follows the first pen contact, never the device or the
  platform. **Read [UX.md](UX.md) before changing a layout, a control size, a
  dialog or a color.**
- The side panel arms an effect as a brush, with its strength and size. The
  on-canvas selection overlay applies one to the whole layer or selection: its
  dialog opens over the undimmed canvas, so the result shows while the strength
  changes.
