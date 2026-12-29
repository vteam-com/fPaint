# Brushes & Effects — the tool model

This is the single source of truth for how fPaint organizes the tools that
change pixels. Both the end-user help and the contributor rules point here.

If you are adding, moving, or renaming a tool, read the
[Design rules for contributors](#design-rules-for-contributors) section first.

---

## The core idea

**A brush is something you paint. Selection is a mask.**

Pixel-changing tools split by **interaction shape** into two side-panel
sections:

- **Brush** — freehand painters that deposit or move pixels along a stroke
  (pencil, brush, smudge, eraser), *plus the effects* (blur, sharpness,
  brightness, …). An effect is just a brush: pick one and it **arms as a
  brush**; paint to apply it along your stroke. In this section an effect *is*
  a brush — no separate "effect mode", no mode toggle, no per-effect "Apply"
  button. (Applying an effect to a whole region at once lives on the on-canvas
  selection overlay; see [Whole-region apply](#whole-region-apply).)
- **Elements** — placement / shape tools that commit a discrete shape, region,
  or text object from a click or two-point drag rather than a freehand stroke:
  line, rectangle, circle, fill (paint bucket), text. These are *not* brushes;
  grouping them under "Brush" was misleading, so they get their own section.

The gradient paint bucket is a small live editor: the first tap opens a
non-committed **preview session** with draggable handles; **Apply/Cancel** on
the on-canvas overlay finalizes it (see [Fill sessions](#fill-sessions)).

---

## The two sections

The rail is two flat grids, in this order:

**Brush section** —
Gesture painters: Pencil · Brush · Smudge · Eraser.
Effects: Blur · Sharpness · Brightness · Contrast · Grayscale · Saturation ·
Hue · Noise · Pixelate · Shadow · Vignette.

**Elements section** — Line · Rectangle · Circle · Fill · Text.

| | Gesture tool | Effect |
|---|---|---|
| Backed by | `ToolKind` | `SelectionEffect` |
| Tapping it | selects it as the active tool | arms it as a brush (tap again to disarm) |
| Options shown | that tool's params | brush **size** and **strength** |
| How it applies | paint / place | paint the stroke |

Every tool and every effect **keeps its own brush size**, so sizing the eraser
never resizes the brush (`AppPreferences.brushSizeFor`). The eraser end of a pen
erases at the eraser's size. The brush style and the hatch settings are shared by
the tools that use them, and all of these survive a restart.

Exactly **one tool is active at a time across both sections**: arming an effect
deselects the gesture tool (and swaps in the effect's controls); picking any
gesture tool disarms the effect. The active tool's controls render beneath
whichever section owns it. The highlight, the options panel, and the actual
stroke behavior always agree on one active tool.

---

## Selection is a modifier, not a mode

The selection is **orthogonal**: it clips any tool and gates none.

- With a selection visible, both gesture strokes **and** effects are confined
  to it. This holds even while the **selector tool** is active: an armed effect
  brush paints (clipped to the selection) instead of starting a new marquee —
  the brush wins, the selection just clips it.
- With **no** selection, a stroke paints freely and a whole-region apply targets
  the **whole active layer** — an effect is never a silent no-op waiting for a
  selection.
- Switching tools never clears the selection. The visible selection marquee is
  the cue that the clip is live, and the toolbar's **Cancel Selection** button
  (the selector toggle, which flips to a cancel state whenever a selection
  exists) clears it.

---

## Symmetry is a modifier too

Symmetry painting mirrors strokes around an on-canvas guide. Like the
selection, it changes how tools paint and gates none of them.

- **Which tools:** every stroke tool (pencil, brush, eraser, smudge, blur,
  line, rectangle, circle) and every armed effect brush. The tap tools (fill,
  text) and the selector never mirror, and the guide hides while one of them is
  active, so what the canvas shows always matches what a stroke will do.
- **Modes:** Vertical (left ↔ right), Horizontal (top ↔ bottom), Both (four
  quadrants), and Radial (2–16 segments, optionally mirrored per segment for a
  kaleidoscope). The guide's centre handle moves the axes (snapping to the
  canvas midlines; double-tap to recentre) and its rotate handle turns them
  (snapping to 45° steps).
- **Where it lives:** one editor-wide setting (`SymmetryModel`, session state,
  never persisted), shown as the **Symmetry** row under every tool it applies
  to and under an armed effect's controls. It is one capability in one place:
  the same row, the same state, wherever it appears.
- **How it records:** a path stroke stores its copies as canvas-space
  transforms (`StrokeAction.symmetry`) captured when the stroke starts, and
  every renderer draws the stroke once per transform. Live preview, stroke
  folding, QuickShape, export bounds and whole-canvas rotate/flip/resize all
  follow from that one code path. Smudge, blur and effect strokes render one
  region-bounded patch per copy (each copy smears what the previous one left;
  effects read the pre-stroke layer so overlaps never apply twice). A stroke
  and all its copies are **one** undo entry.
- **Selection still clips:** the clip stays in canvas space, so every copy is
  clipped by the same selection.

---

## The ruler is a modifier too

The ruler is a straightedge laid over the canvas. Like symmetry, it changes
how strokes are laid down and gates no tool.

- **Which tools:** the freehand tools (pencil, brush, eraser, smudge, blur),
  the line, and every armed effect brush. The rectangle and circle (which a
  straight edge cannot draw), the tap tools (fill, text) and the selector never
  follow it, and the ruler hides while one of them is active.
- **Using it:** drag its middle to move it; drag a grip to swing it around the
  *other* end (so it can be laid through two points of the artwork), snapping
  to 15° steps; double-tap its middle to make it level, then plumb. Its angle
  reads in the middle like a protractor, and its tick marks measure canvas
  pixels. Its centre and angle live in canvas space (pan, zoom and view
  rotation carry it with the artwork); its length and thickness are screen
  pixels, so it stays easy to grab at any zoom.
- **Snapping:** a stroke that *starts* beside either long edge (within
  `AppDrawingAssist.rulerSnapDistanceScreen`) locks onto that edge and keeps to
  it, past the ruler's ends if need be, until the pointer lifts; a stroke
  started anywhere else is drawn freely. QuickShape never snaps a ruler stroke
  (it is already straight).
- **Where it lives:** one editor-wide setting (`RulerModel`, session state,
  never persisted), shown as the **Ruler** row beside the Symmetry row under
  every tool it applies to and under an armed effect's controls; the row's
  dialog adds an exact angle and **Center the ruler**.
- **How it records:** nothing new. The canvas gesture handler projects the
  pointer onto the locked edge (`RulerStrokeLock`) before any gesture sees it,
  so every tool lays down ordinary points; symmetry, selection clipping, undo
  and export all work unchanged.

---

## Alpha lock and clipping are layer modifiers

Both belong to a **layer**, not to a tool. They are toggled on its row in the
Layers panel and in its menu, are saved with the document (ORA and TIFF), and
gate no tool.

**Alpha lock** keeps a layer's transparency as it is, so painting only recolors
what the layer already holds.

- **What follows it:** everything that paints: strokes, shapes, fills, text,
  smudge, blur and effects. The fill preview is cut to the layer too.
- **What does not:** commands that move or remove pixels, which are deleting or
  cutting a selection, pasting, transforming, and flipping or rotating.
- **The eraser** would do nothing on a locked layer, so it says so instead. With
  "All layers" on, it skips the locked ones.
- **How it records:** each action keeps whether it was painted under the lock
  (`UserActionDrawing.alphaLocked`), so turning the lock on or off later never
  changes earlier paint. Path strokes, fills and text are composited with
  `srcATop`. Smudge, blur and effects put back the original alpha in the patch
  they commit.

**Clip to the layer below** shows a layer only where the layer under it has
pixels. Shade a shape on its own layer, without staying inside the lines.

- **Several layers in a row** can be clipped: they all share the first unclipped
  layer below them, their *base*. The base's opacity, blend mode and visibility
  apply to the whole group.
- **Nothing is cut away.** The clip is applied when the layers are composited
  (`LayerClipGroup`), so releasing it brings back everything that was painted.
- **Merging** a clipped layer into its base keeps the picture as it was.
- Everything that composites layers must go through `LayerClipGroup.of`: the
  canvas, the stroke cache, export, color picking and the layer picker.

---

## Painting an effect

An armed effect is laid down by **painting** it onto a band, the same as any
brush stroke. Painting stays **region-bounded** (cost scales with the brushed
area, not the whole canvas), so it stays off the slow full-canvas image-transfer
path.

## Whole-region apply

To filter an entire layer or selection at once (rather than brushing it), use
the **on-canvas selection overlay**: make a selection, then pick the effect from
the overlay popup. That opens a live-preview flow with Apply/Cancel
(`startEffectPreview` / `EffectIntensityControls`, in a dialog low over the
canvas; see [Dialogs](UX.md#4-dialogs)). Leaving that dialog by tapping outside
applies the effect on show; Cancel and Escape give it up. The left-panel Brush section deliberately does **not** carry a
whole-region "Apply" button — in the panel, effects are brushes you paint.

---

## Effect strength: bipolar vs unipolar

Each effect declares its slider polarity:

- **Unipolar** (`0 → 1`): Blur, Grayscale, Noise, Pixelate, Shadow, Vignette.
  Zero means none; the slider only adds the effect.
- **Bipolar** (centered `− … 0 … +`): **Sharpness, Brightness, Contrast,
  Saturation, Hue.** The center (0) is no change and the **sign picks the
  direction** — darken/brighten, less/more contrast, desaturate/saturate, hue
  ±, and for Sharpness, soften (blur) vs. sharpen. Bipolar effects default to a
  positive value so the brush does something out of the box; drag through 0 to
  reverse.

Sharpness folds the former separate "Sharpen" and "Edge Soften" into one signed
axis. Heavy blur stays the dedicated **Blur** effect.

---

## Choosing a brush style: the brush library

Brush styles are picked visually, Procreate-style, never from a text list:

- **Inline swatch** (tools panel): the current style drawn as a sample stroke
  plus its name (`BrushStyleSwatch`). Tapping it, or the option's button, opens
  the library.
- **Library dialog** (`BrushLibrary`): every `BrushStyle` as a tile with a live
  stroke preview, grouped by `BrushStyleCategory` (Lines / Sketching / Inking).
  Tapping a tile selects it and the dialog stays open, so styles can be compared.
- **My brushes** (`SavedBrushShelf`), at the top of the library: the artist's own
  brushes. **Save this brush** keeps the current size, style, stabilizer and
  hatch settings under a name (`SavedBrush`); a tile's menu renames or deletes
  it. The color is not part of a brush, so switching brushes never changes it. A
  saved brush is not a tool: Brush, Line, Rectangle and Circle take it as they
  are, and any other active tool gives way to Brush.
- Previews call the real `drawPathWithBrushStyle`, so a tile always matches
  what the brush lays down. A new `BrushStyle` must get a category in
  `BrushStyle.category`; the exhaustive `switch` makes the compiler enforce it.

---

## Canvas-locked patterns: hatching

**Hatch** and **Cross-hatch** are `BrushStyle`s, not tools: pick Brush (or Line /
Rectangle / Circle) and choose them in the brush library (above). The stroke is
a *mask* over a stationary field of parallel lines sampled in canvas space (the
same paper-locked `ImageShader` trick as the Grain style), so overlapping strokes
reveal one coherent hatch rather than stacking lines — which is what makes
hatching usable for shading. The paint bucket offers the same pattern as a
**Hatching** toggle beside Halftone (solid fills only; the two patterns are
mutually exclusive).

The geometry — **angle**, **spacing**, **line weight** — is one shared setting
(`AppProvider.hatchPattern`, a `HatchPattern`) so brushed and filled hatching
line up. Whether the lines are *crossed* is **not** part of that geometry: for
brushes it is the style (`hatch` vs `crossHatch`), for the fill it is
`FillModel.hatchCrossed`. The **Hatching** row shows spacing inline, and its
settings button opens a dialog with all controls plus the cross-hatch switch,
which flips the brush style or the fill flag depending on where it was opened.

Each committed action captures its own copy (`MyBrush.hatch`,
`RegionAction.hatchPattern`), so editing the settings later never changes what
is already on the canvas. Tiles live in `BrushHatch` (a tiny, never-evicted
cache keyed by spacing / weight / crossed; the angle is a shader-matrix
rotation). Until a tile is generated the style falls back to a solid stroke, so
the provider prewarms tiles whenever the geometry or a hatch style is selected.
Strokes stay within the nominal half-width for export bounds, like Grain.

### Hatch marks (stroke-following)

**Hatch marks** is the third hatch `BrushStyle` and the opposite mechanism:
nothing is canvas-locked. Every `spacing` pixels along the path a discrete mark
is emitted, heading `angleDegrees` *relative to the stroke direction* (90° =
perpendicular, so the drag line is the base and marks fan out to one side), with
its thick end (the brush size) on the path and its tip `length` pixels away.
`taperPercent` thins the mark to a point **and** fades it out toward the tip;
`curvePercent` bends it. This is the pencil / comic-book feathering look where
each mark reads as its own stroke. Settings live in `HatchMarks`
(`AppProvider.hatchMarks`, captured per stroke as `MyBrush.marks`) and are edited
from the **Hatch marks** row (length inline, everything else in its dialog).
Rendering (`drawPathHatchMarks`) is one filled, gradient-shaded polygon per mark
around a quadratic spine — synchronous, no tiles — and export bounds outset by
the mark length. It is a brush style only; the paint bucket keeps the pattern.

---

## Fill sessions

**Both** fill modes use the same tap-to-sample / drag-to-adjust-tolerance gesture
as the Edge Detection wand: tap to fill, then drag horizontally to grow/shrink
the filled region's colour tolerance live (with the tolerance HUD + haptics),
re-previewing the region as it changes. The tolerance-drag anchor state is shared
with the wand in the gesture handler.

**How the live preview renders (both modes).** The preview is a **held action**
painted by a lightweight canvas overlay ([lib/widgets/fill_preview_overlay.dart](lib/widgets/fill_preview_overlay.dart)) —
it is **never** baked into the layer or the undo stack until committed. The region
is resolved by the **cached-pixels + isolate** flood fill (`getRegionPathFromLayerImage`,
the same fast path the Edge Detection wand uses), and drawn with the *same*
`renderRegion` the commit uses (so the preview is pixel-identical). Re-previewing
while dragging is therefore O(region path), not a full-canvas re-composite — the
key perf fix. A monotonic version token drops stale async resolves.

**Solid** fill commits the held preview as exactly one undoable action on release
(a plain tap with no drag just fills).

**Gradient** fill (linear/radial) opens a live, bounded **preview session**:

- The first canvas tap seeds the gradient handles and the held preview. Dragging
  from that tap (or pressing empty canvas again and dragging) adjusts the region's
  tolerance live; dragging handles / editing stops re-resolves and repaints the
  overlay.
- **Apply** (green check on the on-canvas overlay) commits the preview as
  **exactly one** undoable action. **Cancel** (red X) discards it with **zero**
  undo entries. Releasing the tolerance drag does **not** commit — the session
  stays open for handle editing.
- The session also finalizes implicitly: switching tools or undo/redo **applies**
  it; **Escape** cancels it.

**Filling line art.** Two distances in canvas pixels, off at zero, sit under the
tolerance for every fill mode. They are one setting (`FillRegionOptions`), kept
between sessions. They belong to the paint bucket only: the Edge Detection wand
selects exactly what matches.

- **Close gaps** (`FillGapCloser`) keeps the fill from leaking through a break in
  the lines up to that wide. A passage counts as a gap only when it is narrow
  beside the areas on **both** sides of it, so a shape that merely gets thinner
  still fills to the end, corners included.
- **Expand under lines** (`FillExpander`) grows the fill beneath the soft edge of
  the lines, so no pale rim is left. It stops at the core of a line and never
  comes out on the other side, however far it is set to grow.
- **All layers**, the toggle in the Layers panel header, makes the bucket follow
  everything that shows, as it does the wand; Ctrl/Cmd does so for one tap. Ink
  on one layer, then color on a layer under it: that is where expanding pays
  off, since on the ink's own layer the fill covers the edge of the line.

Regions are resolved one at a time (`FillPreviewSession.holdLatest`): a tolerance
drag drops the requests it has already overtaken instead of running them all.

This replaced two earlier models: `undoProvider.undo()`-per-edit (corrupted the
shared undo stack — the original flakiness), then baking the preview into the
layer per step (a full-canvas readback + re-composite each step — far too slow at
62 MP). Because the preview is now overlay-only, a flatten/export does **not**
capture an un-applied preview — commit or Apply first.

---

## Colors: palettes and the reference picture

Both set the active tool's color and are not tools: picking a color never changes
the active tool.

- **My palettes** (`PaletteShelf`) sits under **Top colors** in the tools panel,
  for every tool that has a color. Top colors are read from the artwork; a
  palette (`ColorPalette`) is the artist's own, stored in `AppPreferences`. One
  is in use at a time, and the color picker shows it too. Deleting one offers an
  undo instead of asking first.
- **A palette from a picture** (`extractPaletteFromImage`) works on a small copy.
  It picks colors that are common, saturated and different from each other: the
  most common ones alone would be a dozen shades of the same sky.
- **The reference picture** (`ReferenceWindow`, state in `ReferenceWindowModel`)
  floats over the canvas. It is no layer and no part of the document: never
  painted on, saved, exported or undone. It lasts for the session, across
  documents. Its own touches never reach the canvas, and every touch beside it
  does.

---

## Quick menu (accelerator, not a section)

Right-click, a pen barrel-button press, or a touch-and-hold on the canvas opens
a radial **quick menu** at the pointer: the six most recently used rail tools
plus **My brushes** (once one is saved), **Select** and **Undo** on the ring,
recent colors on an inner arc, and a centre puck that scrubs brush size (and, with an effect armed, strength — drag
up / down). A pen or finger that opened it can flick toward a slot and lift to
pick it.

My brushes, Select and Undo each fan out an **outer sub-ring** beside themselves
rather than acting alone. My brushes shows the latest saved brushes, and opens as
soon as a pressed pen or finger points at it: slide on out to a brush and lift to
take it, all in one gesture. Select shows the selection modes (picking one arms the
selector in that mode) followed by **Add / Remove** (toggles that keep the ring
open so a mode can be picked next), **Invert**, and **Cancel selection** — the
same calls the on-canvas selection sub-toolbar makes. Undo steps back once and
shows Undo / Redo, which stay open for further steps. Redo is rare, so it lives only on that sub-ring.

It is an **accelerator**, like the B / E / S keys — not a third section and not
a second home for any capability. It only offers tools that already live in
the rail, and activates them through the same `activateTool` path, so the
one-active-tool rule, highlights, and options panel stay in agreement. Do not
add a capability that exists *only* in the quick menu.

---

## Design rules for contributors

These are the invariants. Breaking one is a design regression, not just a code
change.

1. **Two sections by interaction shape.** *Brush* holds the freehand painters
   (pencil, brush, smudge, eraser) and every effect, all used by
   picking-then-painting. *Elements* holds the placement/shape tools (line,
   rectangle, circle, fill, text). Do not move a placement tool into Brush or a
   freehand/effect tool into Elements, and do not add a third section or an
   "effect mode" toggle. Within Brush, an effect is still just a brush.

2. **In the panel, an effect is a brush — full stop.** A new effect must arm as
   a brush (size + strength controls) and be applied by painting. Do not add a
   whole-region "Apply" button to the panel; whole-region apply is the selection
   overlay's job (`startEffectPreview`), keeping the panel purely a brush
   palette.

3. **One capability, one place.** A given effect must not be selectable twice.
   (Blur is an effect only. The `blurBrush` `ToolKind` and its pixel-brush
   engine are kept in code for rendering/export/prefs and a possible fast
   Apply-paint path, but it is **not** in the rail.)

4. **Selection clips, never gates.** Any new tool must honor a visible selection
   and must still work with no selection (targeting the whole active layer).

5. **One active tool at a time.** Arming an effect must disarm the gesture tool
   and vice-versa; highlight + options panel + stroke behavior must stay in
   agreement.

6. **Paint stays region-bounded.** Never route a painted effect stroke through a
   full-canvas transform — that hits the CPU↔GPU transfer wall. Bound it to the
   brushed region.

7. **Guard the no-op commit.** A bipolar effect at strength 0 returns the *same*
   image instance. Any commit path that disposes its captured source **must**
   check `identical(processed, source)` and bail before drawing, or it crashes
   with "non-genuine Image" (see `commitEffectBrushStroke`).

8. **Symmetry follows the stroke, not the tool.** A new stroke tool must
   record `activeStrokeSymmetry` when its stroke starts (path strokes) or
   render one patch per copy (pixel strokes), and list
   `ActionOptions.symmetry`. A tap tool must not.

9. **The ruler moves the pointer, not the stroke.** A new stroke tool follows
   the ruler by listing `ActionOptions.ruler` and having its canvas gesture
   report `followsRuler`; the handler then hands it positions already on the
   ruler edge. Never special-case the ruler inside a renderer. A tool that
   cannot draw a straight edge (rectangle, circle) or a tap tool must not list
   it.

10. **Alpha lock follows the action, not the tool.** Anything new that paints
    goes through `recordExecuteDrawingActionToSelectedLayer`, which stamps the
    layer's lock on it. A tool that commits a finished patch must restore the
    original alpha itself (`restoreAlphaInPlace`).

11. **Localize and constant-ize.** New tool/effect labels go through
   `AppLocalizations`; no inline strings or magic numbers (see
   [RULES.md](RULES.md) / [AGENTS.md](AGENTS.md)).

---

## Code map

| Concern | File |
|---|---|
| The rail (Brush + Elements sections: grids + active-tool controls) | [lib/panels/tools/tool_family_rail.dart](lib/panels/tools/tool_family_rail.dart) |
| Section orders + builders (`kBrushToolOrder`, `kElementToolOrder`, `brushSectionTools`, `elementSectionTools`) | [lib/models/tool_descriptor.dart](lib/models/tool_descriptor.dart) |
| Gesture tool labels | [lib/models/tool_family.dart](lib/models/tool_family.dart) |
| Effect definitions, polarity, `apply()` | [lib/models/selection_effect.dart](lib/models/selection_effect.dart) |
| Saved brushes: value type, actions | [lib/models/saved_brush.dart](lib/models/saved_brush.dart), [lib/providers/app_provider_saved_brushes.dart](lib/providers/app_provider_saved_brushes.dart) |
| My brushes shelf in the library | [lib/widgets/saved_brush_shelf.dart](lib/widgets/saved_brush_shelf.dart) |
| Palettes: value type, actions | [lib/models/color_palette.dart](lib/models/color_palette.dart), [lib/providers/app_provider_palettes.dart](lib/providers/app_provider_palettes.dart) |
| My palettes in the tools panel, making one from a picture | [lib/widgets/palette_shelf.dart](lib/widgets/palette_shelf.dart), [lib/widgets/palette_maker.dart](lib/widgets/palette_maker.dart), [lib/helpers/palette_extraction.dart](lib/helpers/palette_extraction.dart) |
| Reference picture: state, window, gestures on the picture | [lib/models/reference_window_model.dart](lib/models/reference_window_model.dart), [lib/widgets/reference_window.dart](lib/widgets/reference_window.dart), [lib/widgets/reference_picture_view.dart](lib/widgets/reference_picture_view.dart) |
| Hatch geometry value type | [lib/models/hatch_pattern.dart](lib/models/hatch_pattern.dart) |
| Hatch tile cache + canvas-space shader | [lib/models/brush_hatch.dart](lib/models/brush_hatch.dart) |
| Hatch marks geometry + tapered-mark renderer | [lib/models/hatch_marks.dart](lib/models/hatch_marks.dart), [lib/models/hatch_marks_renderer.dart](lib/models/hatch_marks_renderer.dart) |
| Hatch marks settings dialog | [lib/widgets/hatch_marks_picker.dart](lib/widgets/hatch_marks_picker.dart) |
| Hatch rendering (`drawPathWithBrushStyle`, `applyHatchPaint`, `renderRegion`) | [lib/models/render_helper.dart](lib/models/render_helper.dart) |
| Hatching settings dialog + shared option row | [lib/widgets/hatch_settings_picker.dart](lib/widgets/hatch_settings_picker.dart), [lib/panels/tools/hatch_tool_option.dart](lib/panels/tools/hatch_tool_option.dart) |
| Effect display labels | [lib/models/effect_labels.dart](lib/models/effect_labels.dart) |
| Alpha lock when rendering actions, and in pixel patches | [lib/providers/layer_provider_action_render.dart](lib/providers/layer_provider_action_render.dart), [lib/helpers/alpha_lock_pixels.dart](lib/helpers/alpha_lock_pixels.dart) |
| Clipped layers: which belong together, and drawing them | [lib/providers/layer_clip_group.dart](lib/providers/layer_clip_group.dart) |
| Armed effect-brush state | [lib/models/effect_brush_model.dart](lib/models/effect_brush_model.dart) |
| Gesture actions | [lib/models/user_action_drawing.dart](lib/models/user_action_drawing.dart) |
| Shared tool activation (`activeTool`, `activateTool`) + quick menu actions | [lib/providers/app_provider_quick_menu.dart](lib/providers/app_provider_quick_menu.dart) |
| Quick menu overlay / gestures | [lib/widgets/quick_menu.dart](lib/widgets/quick_menu.dart), [lib/widgets/canvas_gesture_handler_quick_menu.dart](lib/widgets/canvas_gesture_handler_quick_menu.dart) |
| Paint commit, overlay preview flow, selection clipping | [lib/providers/app_provider_selection_effects.dart](lib/providers/app_provider_selection_effects.dart) |
| Fill preview builders (solid tolerance-drag + gradient) | [lib/providers/app_provider_tools.dart](lib/providers/app_provider_tools.dart) |
| Fill preview lifecycle (`commitFillPreview` / apply / cancel) | [lib/providers/app_provider.dart](lib/providers/app_provider.dart) |
| Closing gaps and expanding under lines | [lib/providers/fill_gap_closer.dart](lib/providers/fill_gap_closer.dart), [lib/providers/fill_expander.dart](lib/providers/fill_expander.dart) |
| Tap-to-fill + drag-to-adjust-tolerance gesture (shared with wand) | [lib/widgets/canvas_gesture_handler_state_methods.dart](lib/widgets/canvas_gesture_handler_state_methods.dart) |
| Gradient fill on-canvas handles + Apply/Cancel overlay | [lib/widgets/fill_widget.dart](lib/widgets/fill_widget.dart) |
| Symmetry settings, copies and guide geometry | [lib/models/symmetry_model.dart](lib/models/symmetry_model.dart), [lib/models/stroke_symmetry.dart](lib/models/stroke_symmetry.dart) |
| Which strokes mirror (`isSymmetryActive`, `activeStrokeSymmetry`) | [lib/providers/app_provider_symmetry.dart](lib/providers/app_provider_symmetry.dart) |
| Symmetry row, controls and dialog | [lib/widgets/symmetry_tool_option.dart](lib/widgets/symmetry_tool_option.dart), [lib/widgets/symmetry_controls.dart](lib/widgets/symmetry_controls.dart) |
| On-canvas symmetry guide + handles | [lib/widgets/symmetry_guide_overlay.dart](lib/widgets/symmetry_guide_overlay.dart) |
| Ruler placement, angle, grips and stroke snapping | [lib/models/ruler_model.dart](lib/models/ruler_model.dart), [lib/models/ruler_stroke_lock.dart](lib/models/ruler_stroke_lock.dart) |
| Which strokes follow the ruler (`isRulerActive`, `rulerStrokeLockAt`) | [lib/providers/app_provider_ruler.dart](lib/providers/app_provider_ruler.dart) |
| Projecting a locked stroke onto the ruler edge | [lib/widgets/canvas_gesture_handler_state_methods.dart](lib/widgets/canvas_gesture_handler_state_methods.dart) (`_startGesture`, `_followRuler`) |
| Ruler row, controls and dialog | [lib/widgets/ruler_tool_option.dart](lib/widgets/ruler_tool_option.dart), [lib/widgets/ruler_controls.dart](lib/widgets/ruler_controls.dart) |
| On-canvas ruler + grips | [lib/widgets/ruler_guide_overlay.dart](lib/widgets/ruler_guide_overlay.dart), [lib/widgets/ruler_painter.dart](lib/widgets/ruler_painter.dart) |
| The on/off row both modifiers share | [lib/widgets/stroke_modifier_tool_option.dart](lib/widgets/stroke_modifier_tool_option.dart), [lib/models/stroke_modifier_toggle.dart](lib/models/stroke_modifier_toggle.dart) |
