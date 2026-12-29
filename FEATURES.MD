# fPaint Features

This document lists the features currently available in fPaint.

## User Features (Quick List)

- Draw with freehand, line, rectangle, and circle tools
- Save your own brushes by name, and keep a separate size for every tool
- Smooth shaky strokes with the Stabilizer, and hold at the end of a stroke to snap it into a clean shape
- On touchscreens: two-finger tap to undo, three-finger tap to redo
- Add and style text on the canvas
- Fill areas with solid, linear gradient, or radial gradient colors
- Color line art: the fill closes gaps in the lines and reaches under their soft edges
- Use rectangle, circle, lasso, and magic wand selections
- Duplicate a selected region quickly without overwriting existing clipboard contents
- Scale, rotate, and transform selected content
- Work with multiple layers, including visibility, opacity, rename, and merge
- Lock a layer's transparency to recolor it without going over its edges, or clip a layer to the one below to shade it
- Resize/crop the canvas with anchor positioning
- Save and export artwork as ORA, PNG, JPEG, TIFF, WEBP, and HEIC (macOS)
- Import images in PNG, JPEG, TIFF, WEBP, HEIC, ORA, and PSD (Photoshop) formats
- Recover unsaved work automatically when restarting the app
- Use the app across iOS, Android, macOS, Windows, Linux, and Web
- The layout adapts to the space available, from a phone in either orientation to a wide desktop window
- On a phone, tools and layers open in a bottom sheet within reach of a thumb, and every control keeps clear of the notch and home indicator
- Embed the same editor in your own Flutter app with the `fpaint` package from pub.dev

## Detailed Feature Inventory

## Platform and App Experience

- Cross-platform app built with one Flutter codebase
- Runs on iOS, Android, macOS, Windows, Linux, and Web
- Ships as the `fpaint` package on pub.dev too: Flutter apps embed the editor
  through `package:fpaint/fpaint.dart`, the same library the standalone app is
  built on (see the README)
- Touch, mouse, and stylus-friendly interaction model
- Adaptive layout (see UX.md), chosen by the editor's own size rather than the
  device: compact (canvas first, with a current tool and color strip and the
  panel as an overlay), medium (the panel as a narrow rail) and expanded (the
  full panel). The panel's state is remembered for each size, so rotating a
  tablet and back restores it. Embedded in a host app, the editor sizes itself
  by the pane it is given
- Controls size themselves for the input in use (compact for a mouse or
  trackpad, large for touch and pen), switching only when a tap or stroke
  completes; Settings › Control size can fix either size
- The first pen contact turns on pen-only drawing (fingers move the view),
  with an Undo on the notice
- Localized UI support (via Flutter localization)
- Automatic recovery/restore flow for unsaved artwork on startup
- Welcome on every platform: the first time, a mountain lake paints itself on
  the empty canvas, lit for the user's time of day and signed with the current
  time, while the side panel points out each tool at work. It then fades behind
  "Draw anywhere to begin". Later web visits show only that line; the installed
  apps show the welcome once, and never to someone who already has recent files.
  It is an overlay, never part of the artwork: the canvas takes strokes
  throughout, and the first one clears it. It does not play over a restored
  draft or an opened file

## Tools: Brushes & Effects

Every pixel-changing tool lives in one **Brush** section and is used the same
way — pick it, then paint. **Effects are brushes too.**

- **Gesture tools** — Pencil/Freehand, Brush, Smudge, Line, Rectangle, Circle,
  Fill, Eraser, Text.
- **Effects** — Blur, Sharpness, Brightness, Contrast, Grayscale, Saturation,
  Hue, Noise, Pixelate, Shadow, Vignette. Tapping one **arms it as a
  brush** (with size + strength); paint it on. (To filter a whole layer or
  selection at once, pick the effect from the on-canvas selection overlay.)

The **selection** is a modifier that clips any tool and gates none. Bipolar
effects (Sharpness, Brightness, Contrast, Saturation, Hue) use a centered
slider where the sign chooses the direction (e.g. darken ↔ brighten).

📖 Full design rules and rationale:
**[BRUSHES_AND_EFFECTS.md](BRUSHES_AND_EFFECTS.md).**

## Drawing and Painting Tools

- Freehand painting workflow with adjustable brush settings
- Every tool and effect keeps its own brush size; the sizes, the brush style and
  the hatch settings are remembered between sessions
- **My brushes**: save the current size, style, stabilizer and hatch settings
  under a name, from the top of the brush library. Pick them again there or from
  the quick menu; rename or delete them from their menu
- On-canvas brush size slider on the left or right edge (a setting), shown
  whenever the side panel's own size slider is out of view
- Smudge tool (paint-driven)
- Line tool
- Rectangle tool
- Circle tool
- Eraser tool
- Text tool
- Fill tool

## Drawing Assists

Procreate-style assists that work the same with a mouse, trackpad, pen, or
finger. Distances are measured on screen, so they feel the same at any zoom.

- **Stabilizer (StreamLine)** — a slider (0–100 %) on the Pencil, Brush and
  Eraser options. The stroke tip trails the pointer on a "pulled string", so
  hand jitter never reaches the canvas. On lift, the stroke catches up to
  where you let go.
- **Snap shapes on hold (QuickShape)** — finish a freehand stroke and keep
  the pointer still for about half a second. The stroke snaps to a clean
  **line**, **arc** or **polyline** (open strokes), or an **ellipse** (tilt
  kept), **rectangle** or **polygon** (closed strokes). Smooth curves and
  scribbles are left as drawn. A banner names the shape, and one undo removes
  the whole stroke. Toggle in Settings.
- **Finger tap gestures (touchscreens)** — two-finger tap undoes,
  three-finger tap redoes, with a banner and haptic confirmation. A pinch, a
  pan or a landing pen never triggers them. Toggle in Settings (hidden on
  macOS).
- **Quick menu (circle puck) on every device** — touch-and-hold one finger on
  the canvas, press the pen's barrel button, or right-click (a two-finger
  trackpad tap on a Mac). Slide to a slot and lift to pick it. This follows
  the cross-platform convention: finger taps undo/redo on touchscreens, and
  right-click opens the radial menu on desktop (as in Krita's pop-up palette).

## Fill Modes and Color Workflows

- Solid fill with a single color
- Linear gradient fill with 2 or more color stops
- Radial gradient fill with 2 or more color stops
- **Close gaps**: the fill does not leak through breaks in the lines up to the
  width you set, up to 50 px
- **Expand under lines**: the fill reaches under the soft edge of the lines, up
  to 20 px, without ever coming out on the other side
- With **All layers** on, the fill follows the lines of every visible layer, so
  the color can go on a layer of its own under the ink
- Side-panel gradient color list editor: add, remove (minimum 2), and reorder color stops
- Long-press on a canvas gradient handle to change its color directly on the canvas
- Color picker workflows, including eyedropper support
- Palette/color panel workflows for brush, fill, and text colors
- **My palettes**: named palettes under the tools, kept between sessions. Add
  the current color, tap a swatch to use it, and hold or right-click one to
  remove it. The palette in use also shows in the color picker
- **Make a palette** from the artwork, from a picture file or from the reference
  picture: up to 12 colors that sum it up, small accents included

## Reference Picture

- Keep a picture beside your canvas (**Reference picture** in the main menu, the
  View menu on macOS, or drop a file and choose **Use as Reference**). Any format
  fPaint opens works, layered files included
- It floats over the canvas and is never part of the artwork, the saved file or
  an export. Drag its title bar to move it and its corner to resize it
- Tap to pick a color from it, or press and drag to look for one: a bubble shows
  the color, and lifting takes it
- Pinch, scroll or use a trackpad to zoom in; one button shows it whole again
- It stays while you open other files, until you close fPaint

## Selection and Editing

- Rectangle selection
- Circle selection
- Lasso selection
- Magic Wand selection
- Selection math modes: replace, add, remove, invert
- Region erase operations based on active selection
- One-step Duplicate action for active selections
- Selection-aware actions: copy, cut, duplicate, and effects auto-select the entire active layer when no selection exists (see [SCENARIO_SELECTION_CONTEXT](scenarios/SCENARIO_SELECTION_CONTEXT.md))

## Transform Capabilities

- Dedicated transform tool/workflow
- Selection overlay controls for scale and rotation
- Drag handles for selection deformation/reshaping
- Live scale and rotation feedback during edits
- Canvas rotation
- Canvas flip support
- Selection-aware flip: flips only the selected region when a selection exists, otherwise flips the entire canvas
- Selection-aware rotate 90°: rotates only the selected region when a selection exists, otherwise rotates the entire canvas

## Layers

- Multi-layer editing workflow
- Add, rename, switch, and remove layers
- Merge layers
- Layer visibility control
- Layer opacity control
- Lock transparency: painting only recolors what the layer already holds, with every brush, effect, shape, fill and text
- Clip to layer below: the layer shows only where the one under it has pixels, and releasing it brings everything back. Several layers can share one base
- Both are saved in ORA and TIFF files, and opened from Photoshop PSD files

## Canvas Management

- Canvas resize/crop via canvas settings
- Resize anchor positioning support
- Canvas size feedback during edits

## File Handling and Formats

- OpenRaster (ORA) support
- PNG support
- JPEG support
- TIFF support
- WEBP support
- HEIC support (import on all platforms; export on macOS)
- Save/export workflows through app UI
- Correct save/load handling for layer visibility in ORA

## Interaction and UX Enhancements

- Free canvas view rotation at any angle: two-finger twist (touch and trackpad),
  Shift + right-drag (mouse), and `[` / `]` keyboard nudges. A 7° dead zone keeps
  ordinary pinch-zooms upright, angles snap to each 45°, a live readout shows the
  current angle, and Shift+`[` (or fit-to-window) returns the view upright. Pure
  view state: no pixels change and nothing enters undo — distinct from the
  destructive Rotate Canvas 90° action
- Copy and paste UX improvements for touch devices
- Keyboard shortcut for duplicate: Cmd+D (macOS), Ctrl+D (Windows/Linux)
- Haptic feedback on scale and rotate gestures
- Display dimensions while drawing selection rectangles
- Updated icon set using SVG assets
- Effects (Blur, Sharpness, Brightness, Contrast, Grayscale, Saturation, Hue, Noise, Pixelate, Shadow, Vignette) live in the Brush section, armed as a brush and painted on; whole-layer/selection apply is available from the on-canvas selection overlay — see [BRUSHES_AND_EFFECTS.md](BRUSHES_AND_EFFECTS.md)

## Quality and Testing Support (Project Capability)

- Comprehensive widget/unit test workflows for drawing and editing scenarios
- Test video recording support for interaction playback
- Test overlay visualization for tap targets
