<!-- markdownlint-disable MD024 -->

# Changelog

All notable changes to this project will be documented in this file.

## [2.5.4+21] - 2026-12-30

### Change

- Show the document's full path in the desktop title bar
- Undo and redo on the layer that was edited, not the selected one

## [2.5.3+20] - 2026-12-30

### Change

- Apply a transform, duplicate or effect to the layer it was started on
- Keep a translucent layer from fading a little more each time it is resized, cropped, transformed, smudged or given an effect

## [2.5.2+19] - 2026-12-30

### Change

- Name the app "Paint by VTeam" in the store listings
- Redraw the icons, enlarge touch targets and make colors consistent
- Let the view turn past its 45° snaps, and keep the selection when another layer is deleted
- Fix layer menu targets, finger taps after the quick menu and blend mode undo; add haptics
- Share the widgets' repeated containers, labels and drag detectors

## [2.5.1+18] - 2026-12-29

### Change

- Keep a translucent layer's look when saving ORA and TIFF, hide the layers of a hidden ORA group, and export ImportFileFormat (#12)

## [2.5.0+17] - 2026-12-29

### Change

- Artist workflow (#11)

## [2.4.2+16] - 2026-12-28

### Change

- Speed up the test suite and raise coverage to 97.5%
- Remove unused width, color and retainedImages parameters in app_button_row, tools_panel and app_provider_layer_append, hardcoding the preview width and defaults, and cover NonRenderingAction.copyWith
- Add LaunchImage.imageset launch images so the app opens on a branded splash screen instead of a blank one
- Overview: a hero with the checks' progress, then the score, errors, warnings, lints and actions, and the code at a glance; every check one actionable row, in its place from the project's opening, none told twice; platforms named; section title actions at the end
- Improve the editor on small phones, foldables and tablets
- Remove duplicated shortcut labels, angle snapping and crop code
- Fix smudge patches on canvas flip and early preference changes
- Make the canvas full screen on foldables and tablets
- Remove the redundant menu button from the phone toolbar
- Make the phone canvas full screen and move the size slider
- Optimize the compact layout for iPhone

## [Unreleased]

### Change

- Show every selection option on foldables and tablets, in a bar along the bottom of the canvas
- Keep at least half the width for the artwork when the side panel opens on an unfolded phone
- Keep the brush color in view on the narrow side panel
- Fit the canvas and image size sheets on small phones, with Apply above the keyboard in landscape
- Keep the side panel at the width it was dragged to, within half the editor, when rotating or resizing

### Fix

- Keep the Transform buttons, quick menu, ruler and brush size ring clear of the side panel and toolbar on tablets and foldables
- Keep the bottom selection handles, and the gradient's Apply and Cancel, clear of the selection bar
- Open a menu upwards when it does not fit below its button
- Keep the layout steady on Android tablets when the system bars appear
- Never show only one of the two zoom buttons

## [2.4.1+15] - 2026-12-27

### Change

- update archive to 4.8.3 and image to 4.15.1 in pubspec.yaml
- DRY Review: Merge duplicated code in the fill, smudge, guides, tests and CI
- Ubuntu CLI install and Homebrew
- Consolidate the menus and add Check for Updates to About
- Welcome new users on every platform, not only the web
- Fail tool/check.sh when flutter analyze reports issues

## [2.4.1+14] - 2026-12-26

### Change

- Welcome web visitors with a painting that makes itself
- fix missing linux app icon on Ubuntu dock

## [2.4.1+13] - 2026-12-26

### Change

- Publish the package to pub.dev with test builds too
- Release every platform with one command
- Show the brush size edge slider only when the panel's slider is out of view
- Adapt the layout to the editor's size, not the device
- Rewrite the README around the screenshot and a features image

## [2.4.1+10] - 2026-12-25

### Change

- Release iOS and Android builds to testers from this Mac
- Release iOS and Android builds to testers from this Mac
- Fix bugs where duplicated logic had drifted apart

## [2.4.0+9] - 2026-12-25

### Change

- new feature "Ruler"
- New feature "Symmetry painting"
- Support all six platforms and make the web build WebAssembly-ready
- Make the package + standalone app duality explicit
- Remove duplication across files, providers, widgets and tests

## [2.3.3+8] - 2026-12-24

### Change

- Publish to pub.dev from tool/release.sh

## [2.3.2+7] - 2026-12-24

### Change

- Add the fpaint.dart entry library for embedding apps

## [2.3.1+6] - 2026-12-24

### Change

- Publish fPaint as a single pub.dev package
- Fix "undoably" typo in drawing_assist_test.dart and add peucker, sxx, sxy, syy, and touchscreen to .vscode/settings.json
- Extract freehand StreamLine and QuickShape into FreehandAssistSession and gesture confirmations into GestureFeedbackController and GestureFeedbackBanner

## [2.3.0+5] - 2026-12-23

### Change

- Add drawing assists: stroke stabilizer, snap shapes on hold, finger-tap undo/redo

## [2.2.2] - 2026-12-21

### Change

- Fix black color swatch on Impeller by isolating the checkerboard layer
- Bump file_picker, material_ui, and path_provider dependency versions and remove flutter_launcher_icons configuration from pubspec.yaml
- Bump dependency versions for file_picker, http, and file_picker_darwin
- Bump file_picker deps and match test fakes to the 4.5.0 saveFile signature
- Use the shared appDialogPreviewScopes wrapper for the appBottomSheetContentPreview and appDialogPreview widgets.
- Add preview widgets appBottomSheetContentPreview and appDialogPreview with previewScopes in lib/widgets/app_bottom_sheet.dart and lib/widgets/app_dialog.dart.
- Add allowed words to .fide-words and rename destination variables to dest across lib and tests.
- Rename destination variables to dest across lib/helpers, lib/widgets, lib/files, and tests, add allowed words in .fide-words, and refresh coverage/lcov.info.
- Bump material_ui to 1.12.0, regenerate fcheck_loc.svg and coverage/lcov.info, and update tool/check.sh to use FCHECK_VERSION 1.6.6.
- add widget Previews

## [2.2.1] - 2026-11-25

### Change

- udpate allowed words
- Release: reuse the commit's CI run instead of re-running checks on tags

## [2.2.0] - 2026-11-25

### Change

- Add tag-driven desktop releases and in-app auto-update
- DRY the brush library: shared hatch/prewarm helpers, tap target, test harness
- Replace brush-style dropdown with a visual brush library
- update packages
- Move magnifying eye dropper and main view states to private classes, make layer selector, tools panel, color selector, side panel, main screen, main shell, transform session, layer actions, layer visibility icon, blend mode, and top menu and layers panel tests, add magnifying eye dropper, main view, layer selector, tools panel, color selector, and side panel tests, fix layer thumbnail, layer selector, tools panel, main view, side panel, layer actions, layer blend mode cancel, main screen, showcase painting helpers, webp Huffman codec, webp transform codec, webp VP8L encoder, color selector, main screen, and list helper, and move webp bit writer, webp cl symbol, list helper, blend mode, tool family rail, and hatch tool option to models and widgets.

## [2.1.3] - 2026-11-16

### Add

- Keyboard shortcuts: Cmd/Ctrl+O opens a document, and Shift+Cmd/Ctrl+N adds a new layer above the selected one.

### Change

- Built with Flutter 3.50. Updated dependencies, including `archive` 4.7.1, `file_picker` 13.3.3, `flutter_svg` 2.4.0 and `image` 4.13.1.
- The undo button's tooltip lists the most recent actions first.
- Linux and Windows builds use the fPaint app icon.

### Fix

- If opening a file failed, the current document took on the new file's name and was marked as saved, so the next Save overwrote the file you had tried to open. A failed open now leaves the current document unchanged.
- Deleting a layer from the Layers panel can be undone.
- Cut on a locked layer now shows the locked-layer message instead of doing nothing.
- The paint bucket could fill the wrong region if the selection changed while the fill was being computed.
- Undo history stays consistent after repeated whole-layer effects on the same layer.
- Exporting to TIFF no longer holds on to a full copy of every layer in memory.
- The layer color palette no longer shows colors from an earlier analysis when the layer changes quickly.

## [2.1.2] - 2026-10-20

### Add

- Store readiness for the App Store and Google Play: listing text in English, Spanish and French, store screenshots, a Play feature graphic, and a submission checklist in `store/README.md`.
- Privacy policy at paint.vteam.com/privacy, linked from the About box.
- Android: opening an image with fPaint from another app (Files, e-mail, "Open with") now loads it.
- Android adaptive launcher icon.
- iOS privacy manifest declaring the file-timestamp access used by Recent files and save backups.

### Change

- Saving an ORA file encodes its layers in parallel instead of one at a time, cutting save time for large canvases.

### Fix

- The iOS and Android entries on the Platforms page linked to an unrelated app. They now link to fPaint on the App Store and Google Play, and the iOS build no longer lists Google Play.
- Android app name now shows as "fPaint" rather than "fpaint", and release builds are signed with the upload key from `android/key.properties`.

## [2.1.1] - 2026-10-15

### Add

- Selection Brush. A new selection mode that lets you paint the selection on: drag over the canvas and a round band the size of the brush is added to the selection. It works with Add and Remove like the other selection modes.

### Change

- Desktop density with a mouse. When you use a mouse, toolbar icons and buttons are smaller and closer together, like a native desktop app, across every page, dialog, and popup. Touch and pen keep the larger targets.
- Updated dependencies, including `archive` 4.5.2.

### Fix

- A quick tap with the paint bucket could leave the fill preview stuck over the canvas. A tap now simply fills (or, for a gradient, places its handles).
- Making a selection no longer leaks a full-canvas image each time, which grew memory use over a session.
- Cancelling the blend-mode menu no longer resets the layer to Normal.
- Rotating the canvas 90° no longer turns pasted and placed images the opposite way to the rest of the drawing.
- "New from clipboard" now asks before discarding unsaved changes and fits the canvas to the image, from every menu and shortcut.
- Corrected the French and Spanish wording of percentage values.

## [2.1.0] - 2026-10-13

### Add

- Quick menu on the canvas. Right-click, press the pen's barrel button, or touch and hold one finger on the canvas to open a radial menu right where you are working. The ring holds your six most recently used tools plus Select and Undo, an inner arc holds your recent colors, and the centre puck changes the brush size when dragged sideways (and an armed effect's strength when dragged up or down). With a pen or finger, slide toward a slot and lift to pick it; lift without aiming and the menu stays open for taps. Tap outside the menu or press Escape to close it.
- Select and Undo open a second, outer ring next to themselves. Select offers the five selection modes, Add and Remove (toggles that keep the ring open so you can pick a mode next), Invert and Cancel selection. Undo steps back once and shows Undo and Redo, which stay open so you can keep stepping. The quick menu is listed in the keyboard shortcuts help.

### Change

- Painting on documents with many layers is faster. While you paint, the layers above and below the one you are painting on are each merged into one image and drawn once, instead of every layer being redrawn each frame.
- Updated dependencies, including `archive` 4.5.1 and `image` 4.12.0.

### Fix

- The "Reset Rotation" button now appears in the top toolbar whenever the view is rotated, at every window width. Before, it was never shown, so the only way back to an upright view was Cmd/Ctrl+0.
- Layers could appear blank on the canvas after opening a file or restoring a draft, even though their thumbnails were correct. A layer whose content changes while its on-screen image is being prepared is now redrawn.

## [2.0.7] - 2026-10-07

### Add

- Trackpad pressure on macOS. With a Force Touch trackpad, pressing harder while dragging paints wider Brush strokes, the same way pen pressure does. Turn it on or off in Settings under "Trackpad pressure". The Pencil and a plain mouse still paint at a constant width.
- Erasing across all layers. With the "All layers" toggle on, the Eraser erases every unlocked layer in one stroke, not only the selected layer. Locked layers are left alone.
- Open in place on iOS and iPadOS. Files opened from the Files app, iCloud Drive or another File Provider (such as Synology Drive) save back to the original document, not to an imported copy. iOS now also recognizes OpenRaster (`.ora`) files, so "Open in fPaint" offers them as well.

### Change

- The "All layers" toggle moved from the selection sub-toolbar to the header of the Layers panel, next to the layers it affects.
- The Layers panel now scrolls to keep the selected layer in view when the selection changes, whether from the on-canvas layer picker, a new layer, undo, or reopening a file that remembers its last layer.

### Fix

- The layer picker puck and the eyedropper loupe now show the actual pixels under the crosshair on any canvas size and appear immediately. Before, they could take seconds to appear on documents with many layers. The picker now reads every layer at the target pixel in one pass.
- Memory use on large canvases on iPad. Draft autosave and ORA export now limit how many layers they process at once based on canvas size, and a large canvas no longer keeps a full-resolution copy of every layer. Both had caused crashes on large documents.

## [2.0.6] - 2026-09-28

### Add

- Pen pressure for the Brush tool. With a pressure-sensing pen the stroke width now follows how hard you press: the set brush size is what a medium press paints, a light touch paints thinner and a heavy press paints up to twice as wide. A press that fades out tapers all the way down to a 1 px hairline, whatever the brush size, and lifting the pen off a light press ends the committed stroke in that hairline tip, while lifting at a firm press keeps a blunt end. A pressure stroke is drawn as one filled outline, so it stays as responsive as a plain stroke however long it grows and a translucent colour covers it evenly. Pressure applies to the Solid and Soft styles; patterned styles, mouse and finger strokes, and pens that report no pressure paint at a constant width as before.
- An on-canvas brush size slider. A vertical slider along the left edge of the canvas resizes the brush in the Procreate manner: drag up to grow, down to shrink, on a logarithmic scale so small brushes get as much travel as large ones. Sliding the finger sideways away from the track while dragging slows the change for fine control, and a numeric readout rides beside the thumb while the canvas previews the size ring at its true zoomed diameter. It works the same with touch, pen, mouse and trackpad, grows with the input modality, and shows for every brush-sized tool — pencil, brush, eraser, smudge, blur, line, rectangle and circle — and for an armed effect brush.
- `[` and `]` shrink and grow the brush, the convention every major paint application shares. Each press scales the size by 20% and moves it at least one unit, so the keys are useful across the whole range. The Ctrl+Alt (Cmd+Opt on macOS) drag and scroll-wheel resize now also work for an armed effect brush, and all brush-size inputs share one range per tool.

### Change

- View rotation moved from `[` / `]` to `4` / `6` (top row or numeric keypad), following Krita, to free the bracket keys for brush size. Resetting the rotation stays folded into the Cmd/Ctrl+0 canvas fit; the Reset Rotation toolbar button no longer advertises a Shift+`[` shortcut that was never bound.

### Fix

- Opening several files at once from the operating system (Finder, Explorer, a file manager) now opens every one of them. The platform file handler kept a single pending path, so each file that arrived while another was still loading overwrote the one before it and only the last survived. Incoming files are now queued and opened one at a time, in order.

## [2.0.5] - 2026-09-26

### Add

- Open Photoshop `.psd` files. The layer stack is rebuilt rather than flattened: each PSD layer keeps its name, opacity, blend mode, visibility and canvas position. Layer groups are flattened, since the canvas has no groups — the folders are dropped and their children become ordinary layers, with a hidden group's children imported hidden. Blend modes Flutter's compositor cannot express (Dissolve, Vivid/Linear/Pin Light, Hard Mix, Subtract, Divide, and the *Color variants) fall back to Normal. A flattened PSD, or one saved without "Maximize Compatibility" layer data, opens from its merged composite. PSD is import-only; saving still writes ORA, PNG, JPEG, TIFF, WebP or HEIC.

### Fix

- The Linux bundle now wears the fPaint icon. A Wayland application cannot set its own window icon — GTK's list of pixbufs is ignored there — and a compositor takes both the icon and the name of a window from the desktop entry whose file name equals the window's application ID. The Linux application ID was still the Flutter placeholder `com.example.fpaint` while the entry was called `fpaint.desktop`, so nothing could be matched and the bundle drawn with the generic Wayland icon (a "W") in the task bar, the window switcher and the window frame. The ID is now the reverse-DNS name the other platforms use (`com.vteam.fpaint`), the entry is named after it with a matching `Icon` and `StartupWMClass`, and the entry and the icon are installed into `share/applications` and `share/icons/hicolor/512x512/apps`. The first time a bundle runs, the runner publishes that entry into the user's data directory with `Exec` aimed at the directory it is running from, so a downloaded-and-unzipped bundle shows its icon too. An entry installed system-wide is left in charge, and `FPAINT_SKIP_DESKTOP_INTEGRATION` turns the publishing off for packagers. X11 is unchanged: the window icon GTK sets there is still applied, which is what fills in `_NET_WM_ICON`. Because Linux names the application data directory after the application ID, the recovery drafts and preferences of an existing installation are moved from the placeholder directory to the new one the first time this build starts, so no saved work is orphaned.

## [2.0.4] - 2026-09-16

### Update

- Upgraded `file_picker` to 13.1.0, a major version bringing new platform implementations across the board (`file_picker_darwin` 2.1.0, `file_picker_linux` 2.0.0, `android_file_picker` 2.0.0, `windows_file_picker` 2.0.0, `file_picker_web` 4.0.0).
- Moved `material_ui` to a development dependency and updated it to 1.3.0. The app itself is Material-free — its widgets are hand-rolled on `package:flutter/widgets.dart` — and the package is only used by widget tests as a host to pump into, so it no longer ships as a runtime dependency of the app.

## [2.0.3] - 2026-09-15

### Add

- Pick a layer straight off the canvas. Holding Shift+Alt now arms an on-canvas puck that magnifies the pixels under the crosshair and captions them with the name of the layer that owns them, so you can see which layer you are about to select before the pick commits — and on touch, the target is never hidden under your finger. The pick commits on release and the puck disarms, so the next stroke paints as usual.
- The main menu button turns orange while the document has unsaved changes, and the Save entry inside the menu is tinted to match, so an unsaved document is visible without opening the menu.
- Quitting on macOS with unsaved changes now asks for confirmation instead of closing the document silently.
- Tool tooltips include the keyboard shortcut that selects the tool, so the bindings are discoverable from the rail rather than only from the shortcuts reference.
- The color dialog now opens on the **Wheel** picker instead of the sliders; the sliders remain one tap away on the same toggle.

### Fix

- Smudge and blur no longer leave a white fringe around every dab. The pipeline works in straight (un-premultiplied) RGBA, but the GPU upload path expects premultiplied bytes and so divided the colour by alpha a second time, blowing the feathered rim of each dab toward white. The buffer is now converted at the GPU boundary, and both the box downsample and the bilinear upscale interpolate colour weighted by alpha so the undefined RGB of transparent neighbours can no longer bleed into an alpha edge.
- Layer picking no longer stops at a layer that makes no visible difference. Hit-testing read the layer's own alpha, but a layer with an opaque `backgroundColor` paints a full-canvas opaque rect before its action stack, so its alpha was 255 everywhere — in a comic stack (Multiply ink over flat colour) the ink layer's white backing multiplied to a no-op yet claimed every pick. A layer now owns a pixel only when it visibly changes the composite. Cost scales with layer count rather than canvas area (2 ms for 12 layers at 4000x4000).
- Hiding and showing a layer is now immediate. Toggling visibility went through `clearCache`, which forced a full-canvas thumbnail re-render and dropped the display projection, so the next paint replayed the whole action stack at full resolution — seconds of stall on a large canvas before the eye icon could even repaint. Visibility is a compositing flag, not content, so it now just notifies.
- Pasting an image copied from another application works again on macOS and Linux. The 2.0.1 Windows transparency fix replaced the `pasteboard` dependency with a vendored copy that declared a Windows plugin only, so on every other desktop platform the clipboard channel had no handler registered and each read failed. Image clipboard access now goes through `imclipboard`, which ships implementations for all six platforms, and the vendored package has been removed. Pasting an image copied inside fPaint kept working throughout, which is why this looked like an external-app problem.
- Pasting a large image no longer looks like nothing happened. A pasted image was centred at its true pixel size, so anything bigger than the canvas — a Retina screenshot is routinely 2x the default 1024x768 — started with its origin off the top-left corner and its transform handles out of reach. An oversized paste is now scaled down to fit the canvas before the transform session starts, and can be scaled back up from there; an image that already fits is still placed at its true size.
- Tooltips and snackbars no longer render their text with doubled yellow underlines. Both are drawn in an overlay entry, which is its own tree root: with no `DefaultTextStyle` ancestor the labels fell back to `MaterialApp`'s "consider putting your text in a Material" debug style, and styling the `Text` alone did not clear the decoration that fallback supplied. Each label is now wrapped in an explicit `DefaultTextStyle`.
- Alignment haptics on macOS no longer flood the log with `MissingPluginException`s. The haptic tick is cosmetic, so its platform call is fire-and-forget with its failure swallowed; a host with no haptic handler registered (an engine still starting up, or a Runner built before the handler existed) used to log an unhandled exception on every notch of every drag.

### Update

- Upgraded to Flutter 3.47.4 / Dart SDK 3.13.3.
- Replaced the vendored `pasteboard` package with `imclipboard` 0.2.2 for image clipboard access, removing the hand-maintained native Windows plugin from the repository.
- Updated dependencies, including `archive` 4.3.0 and `image` 4.10.1.

## [2.0.2] - 2026-09-12

### Add

- Click-to-pick a layer from the canvas: hold Shift+Alt and click to select the topmost visible layer that owns the pixel under the pointer, so you can find the right layer without hunting through the layer panel. A snackbar confirms which layer was selected, or reports that no visible layer has a pixel there.
- A **Keyboard Shortcuts** entry in the main menu opens the shortcuts reference directly, and the new Shift+Alt layer pick is listed in it alongside the other layer shortcuts.

### Update

- Updated `file_picker` to 12.3.0 and its platform implementations.

## [2.0.1] - 2026-09-11

### Fix

- Transparent images now retain their alpha channel when copied and pasted on Windows.
- The Text tool now loads its bundled font correctly, applies edited font sizes to the canvas, and keeps text in the edit box readable at the default white input style.

## [2.0.0] - 2026-09-08

### Add

- Hatching and cross-hatching. Two new brush styles, **Hatch** and **Cross-hatch**, shade with a canvas-locked field of parallel lines (a second, perpendicular set for cross-hatch): the stroke acts as a stencil over a stationary pattern, so overlapping strokes build one coherent hatch instead of doubling up, and the Line, Rectangle and Circle outlines take the same styles. The paint bucket gains a matching **Hatching** pattern toggle next to Halftone (the two are mutually exclusive) for solid fills. A shared **Hatching** row (angle, spacing, line weight, cross-hatch switch, with spacing inline and the rest in a bottom sheet) drives both the brush and the fill, so brushed and filled hatching line up on the canvas.
- **Hatch marks** brush style for pencil and comic-book feathering: instead of a fixed pattern, each stroke lays down individual tapered marks that fan out from the gesture (perpendicular by default), thinning and fading toward their tips, optionally curved. Its own **Hatch marks** row exposes length inline and angle, spacing, length, taper and curve in a bottom sheet; Line, Rectangle and Circle outlines take the style too.
- Free canvas view rotation at any angle: two-finger twist on touch and trackpad, Shift + right-drag with a mouse, and `[` / `]` keyboard nudges. A 7° dead zone keeps ordinary pinch-zooms upright, angles snap to each 45°, a live readout shows the current angle, and Ctrl+`0` (or fit-to-window) returns the view upright. This is view-only state: no pixels change and nothing enters the undo stack, unlike the destructive Rotate Canvas 90° action.
- Mouse-wheel canvas zoom and right-button panning (with Shift + right-drag rotation) make desktop navigation a one-hand affair, zooming around the pointer and panning without reaching for the toolbar.
- Brush resizing from the canvas: hold Ctrl+Alt (Cmd+Opt on macOS) and drag horizontally to scrub the size in place, or scroll the mouse wheel to step it up and down — no need to open the size slider.
- Multi-layer selection and transformation, working across the layers you have selected rather than a single layer.
- A **Recent colors** shelf, with improved color management, so the shades you just grabbed are one click away.
- Opening Settings from inside an embedded editor, and better canvas-settings lookup when the app is reused as a library.

### Fix

- TIFF files now load correctly.
- Edit-box text selection and the eyedropper's sampling behave as expected.
- Windows performance regressions (including the MRU file list) addressed.

## [1.9.5] - 2026-08-30

### Add

- Support for Microsoft surface Pen

## [1.9.4] - 2026-08-29

### Update

- Upgraded to Flutter 3.47.2.
- Updated packages

### Fix

- Fixed a build failure on macOS, Linux, Windows and web caused by the `file_picker` platform implementations lagging behind their shared interface. All of them are now aligned on `file_picker_platform_interface` 3.2.0.

## [1.9.3] - 2026-08-23

### Update

- Upgraded to Flutter 3.47.0.
- Updated dependencies, including `file_picker` 12, `archive` 4.2.0, `desktop_drop` 0.8.0 and `image` 4.9.2, and pinned the previously floating `intl`, `logging` and `material_ui` versions.
- Migrated the save and open dialogs to the reworked `file_picker` 12 API, which returns a URI instead of a path and replaces the removed single-file picking and window-locking options.

## [1.9.2] - 2026-07-30

### Update

- fPaint is now reusable by other Flutter app

## [1.9.1] - 2026-07-16

### Update

- fPaint can now be embedded inside another Flutter application. The editor no longer assumes it owns the whole app: state is exposed through stock Flutter inherited widgets and it renders without requiring the host to provide a `MaterialApp`.
- Removed the third-party `provider` package (and its `nested` dependency) in favor of stock Flutter state management, so hosting apps are no longer forced onto a particular state-management library.
- Moved the app's assets and fonts into a dedicated `fpaint_assets` package that a host application can depend on and bundle cleanly.
- Reworked the internal module layout to remove cyclic folder dependencies and enforce a clean one-way dependency direction.

## [1.9.0] - 2026-07-05

### Update

- Unified brushes and effects into one experience: every pixel tool now lives in a single Brush section and works the same way — pick it, then paint. Effects such as Blur, Brightness, and Sharpness now arm as brushes with their own size and strength and are painted directly onto the canvas.
- Effects are no longer gated by a selection — with nothing selected, an effect targets the whole active layer instead of waiting for a region.
- Selection is now a persistent modifier that clips any tool: a "Clipped to selection" badge with one-tap clear appears while a selection is active, and switching tools no longer clears it.
- Streamlined the tool groups into Draw and Adjust, with Smudge now sitting beside the paint tools.
- Signed sliders for Sharpness, Brightness, Contrast, and Hue/Saturation — the center is no change and the sign picks the direction. Sharpness now folds the former Sharpen and Edge Soften into a single axis.
- Adjust paint mode now has its own brush-size slider instead of borrowing the ambient brush size.
- Reworked the magic-wand ("Edge Detection") selection with a clearer on-canvas workflow and simpler Add/Subtract selection math.

### Add

- Toggle to show the top 20 colors used in the current image
- Documents now remember the last selected layer when reopened

## [1.8.9] - 2026-07-03

### Update

- Smudge and Blur stroke preview now shows a dashed marquee border
- Added a processing shimmer over the region while a Smudge or Blur is being applied

### Fix

- Smudge or Blur no longer leaves a faint white rectangle around the stroke
- Layers containing text no longer occasionally render as a solid block on the live canvas
- Improved Smudge and Blur stability on large documents

## [1.8.8] - 2026-07-01

### Update

- Real-time Smudge and Blur at any canvas size — brush cost now scales with the stroke, not the canvas dimensions
- Faster brush, pencil, and eraser strokes, including long continuous strokes
- Faster paint-bucket fill and magic-wand selection on large canvases

### Fix

- Runaway memory use during Smudge and Blur on large documents
- Memory leak when cropping multi-layer documents
- Multi-second freeze on the first fill or wand selection after editing a large canvas
- Blur darkening (halos) along transparent edges

## [1.8.7] - 2026-06-30

### Update

- GPU-accelerated Smudge and Blur brushes with a smooth real-time live preview

### Fix

- Runaway memory growth during Smudge/Blur strokes (layer image textures were not released)

## [1.8.6] - 2026-06-27

### Update

- Responsive toolbar actions and selection sub-toolbar behavior
- Selection tool and effect preview refinements
- Improved tooltips and keyboard shortcut hints
- Adjusted UI font sizes for better readability

### Fix

- Removed duplicate UI strings

## [1.8.5] - 2026-06-13

### Add

- Large hover preview for layer thumbnails using the full layer image cache

### Update

- Faster save and export workflow across ORA, PNG, JPEG, WebP, HEIC, and TIFF
- Faster draft recovery snapshots by skipping ORA preview generation when not needed

### Fix

- ORA save preview generation reliability under heavy image-processing test load
- Layer preview popup positioning now avoids clipping at the top and bottom of the viewport

## [1.8.4] - 2026-06-07

### Update

- Smudge and Blur stroke workflow improvements
- Selection and flood fill workflow polish

## [1.8.3] - 2026-05-29

### Fix

- Flood fill gradient handling
- Selection effect reliability

## [1.8.2] - 2026-05-29

### Add

- Polygon selection workflow
- Layer locking controls
- Additional blend modes
- ORA thumbnails in recent-file and import flows

### Update

- Saving now shows progress feedback
- Halftone size picker workflow
- Selection flood fill performance

### Fix

- Runtime crash in affected editing flows
- Linear paint fill rendering
- MRU handling and macOS bookmark-backed save reliability
- Bottom sheet dialog icon display

## [1.8.1] - 2026-05-27

### Add

- New Halftone and Solid Fill tool icons
- Duplicate move workflow with updated shortcut help
- Enable/disable toggle for tool attributes

### Fix

- HEIC decoding now uses the `image` package backend for more reliable imports
- AVIF file loading
- macOS MRU file loading
- Gradient color ordering in the side panel
- Tool attribute secondary controls now collapse correctly while disabled

## [1.8.0] - 2026-05-25

### Update

- Adaptive interaction profiles now scale toolbar and on-canvas controls for mouse, pen, and touch input.
- Toolbar, selector, transform, and overlay action buttons now use more consistent sizing and spacing across pointer modalities.

### Fix

- Custom app buttons now preserve pressed-state feedback more reliably during quick taps.
- Overlay and floating controls now handle tap and drag interactions more consistently.

## [1.7.5] - 2026-05-22

### Fix

- Selection and transform overlay controls now avoid clipping near the viewport edges:
  - Keep default top placement when there is room
  - Flip to bottom when top would clip
  - Fall back to centered placement when both top and bottom would clip
- Escape key handling now consistently cancels active selector and transform overlays

## [1.7.4] - 2026-05-15

### Added

- Enhance Transform
  - Toggle mode: Corners, Edges-Centers, All
  - Edges movement

## [1.7.3] - 2026-05-14

### Fix

- MRU
  - **macOS sandbox file access:** Recent files now use security-scoped bookmarks to maintain persistent access across sessions
  - Import dialog now shows appropriate placeholders for missing or unloadable files (e.g., TIFF, ORA)
  - Error feedback displayed when opening missing or unloadable recent files
  - Thumbnail loading distinguishes between "File not found" and "Preview unavailable" states
  - Discard button available for both missing and unloadable recent file entries

## [1.7.2] - 2026-05-10

### Update

- Update packages

## [1.7.1] - 2026-05-06

### Update

- improve flood fill

## [1.7.0] - 2026-05-05

### Add

- Animated button interactions with improved trackpad-tap support
- Side-panel transition animations for a smoother editing workflow

### Update

- Refined bottom sheet visual consistency across dialogs and panels
- Unified button architecture by splitting icon-only behavior from main button components
- Improved text tool input experience and overall UI consistency (colors and typography)
- Increased special effects intensity controls for stronger visual output

### Fix

- Eyedropper workflow usability improvements
- Undo/Redo control placement and behavior polish

## [1.6.4] - 2026-05-01

### Add

- Multi-stop gradient editing on canvas with draggable inner handles and stop-position support
- Side panel gradient stop percentage editing for inner stops with fixed endpoints (0% and 100%)
- Expanded widget/unit test coverage for gradient stop editor, selection overlay, import dialog, and window state helpers

### Fix

- Gradient stop ordering now swaps both stop colors and stop percentages consistently
- Adding or removing inner gradient stops now preserves existing stop percentages
- New stop insertion color now blends neighboring stop colors for smoother gradients
- Keyboard shortcut handling in text fields no longer blocks expected editing behavior
- Scenario test visual consistency updates for sky and mountain gradients

### Update

- Painting scenario helper flow now configures gradient stops through interactive side-panel behavior
- Project coverage increased to 86.0%

## [1.6.2] - 2026-04-29

### Add

- Most Recently Used (MRU) file list for quick access to recent artwork

### Fix

- Runtime crash on rotate
- Undo feature reliability in painting scenarios
- Code coverage improved to 85%

## [1.6.1] - 2026-04-28

### Fix

- AHEM font handling in text rendering and tests

### Refactor

- Unified app text styles for more consistent typography across the custom widget set
- Moved the former `material_free` widget implementations into `lib/widgets/`

## [1.6.0] - 2026-04-27

### Add

- HEIC image import support (all platforms)
- HEIC image export support (macOS via sips)
- Intensity of Special effects

## [1.5.1] - 2026-04-25

### Add

- Intensity of Special effects

### Refactor

- Clean up package dependencies
- iOS and macOS use SwiftPackageManager

## [1.5.0] - 2026-04-24

### Refactor

- Removed all `package:flutter/material.dart` and `package:flutter/cupertino.dart` dependencies from `lib/`
- Introduced custom zero-Material widget library (`lib/widgets/material_free/`) replacing all Material widgets
- Switched default UI font from Roboto to Inter (SIL OFL, screen-optimized, Apple SF Pro equivalent)

## [1.4.1] - 2026-04-23

### Refactor

- Unified SVG icon system into a single enhanced enum (`AppIcon`) and widget (`AppSvgIcon`)
- Removed redundant icon indirection layers (`AppIconAssets`, `AppToolIconAssets`, `AppAssets`)
- Removed deprecated files (`svg_icon.dart`, `app_svg_icon.dart`, `action_type_icon.dart`)
- Added `icon` property to `ActionType` enum, eliminating `iconFormatActionType` function
- Added `isSelected` parameter to `AppSvgIcon` for consistent selection state handling

## [1.4.0] - 2026-04-21

### Add

- Automatic recovery-restore flow for unsaved artwork at startup

### Fix

- ORA layer [visibility] attribute save/load

## [1.3.0] - 2026-04-17

### Add

- WEBP image format support
- Copy & Paste UX for touch devices
- Display dimensions when drawing the selection rectangle
- Haptic feedback on scale and rotate gestures
- SVG icons replacing Cupertino icons
- Video recording of test runs
- Test interaction overlay with tap target visualization

### Update

- Replaced integration tests with unit tests
- Use structured logging instead of debugPrint
- Use Roboto font in test runs for consistency
- Node.js 24 and Flutter 3.41.7

### Fix

- Crash when flipping canvas with text objects
- Crash when rotating canvas with text objects
- TIF export
- Hardcoded flip action names now use localized strings

### Remove

- cupertino_icons dependency

## [1.2.0] - 2026-04-10

### Add

- Scale, Rotate, and Transform controls directly on the selection overlay
- Live scale and rotation feedback during selection and transform edits
- A dedicated transform workflow that cleanly takes over from selection during active edits

### Update

- Shared overlay controls, localization, and tests for the new editing workflow

## [1.1.1] - 2025-11-01

### Add

- Comprehensive unit test suite for MagnifyingEyeDropper widget
- Integration test coverage with 53.2% overall code coverage
- VSCode test coverage configuration and HTML coverage reports
- Comprehensive documentation for all lib/*.dart files
- LCOV coverage file generation and merging utilities

### Update

- Enhanced documentation quality across entire codebase
- Improved test infrastructure with better mocking and async handling
- Updated VSCode settings for test coverage visualization
- Refactored test utilities for better maintainability

### Fix

- Resolved all failing unit tests (8 test files fixed)
- Fixed MagnifyingEyeDropper widget positioning issues
- Corrected test coverage file paths and configurations
- Improved error handling in test utilities

### Remove

- XCF (GIMP) file format support (experimental implementation removed)

## [1.1.0] - 2025-10-29

### Add

- Text feature
- Canvas rotation
- Tiff file support

### Update

- Remove dead code (getHueAndBrightness functions)
- Upgrade packages
- All deprecated SDK calls

### Fix

- Main canvas rendering
- Resizing of Canvas
- Canvas sizing feedback

## [1.0.6] - 2025-06-03

### Update - Flutter 3.35.7

## [1.0.5] - 2025-03-26

### Add

- Color-EyeDrop feature

## [1.0.4] - 2025-03-20

### Update

- Better experience on mobile phone

## [1.0.3] - 2025-03-05

### Add

- Linear Gradient and Radial Gradient fill

## [1.0.2] - 2025-03-02

### Add

- Crop

## [1.0.1] - 2025-02-28

### Update

- Flutter version: ">=3.29.0"
  
## [1.0.0] - 2025-02-28

### Add

- First release
