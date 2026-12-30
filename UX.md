# UX: Adaptive Layout

fPaint adapts on three independent axes, and each follows its own signal. It
never picks a layout from the device or the platform, and it has no "phone
mode" or "tablet mode" for the user to choose.

| Axis | Decided by | Result | User override |
| --- | --- | --- | --- |
| **Layout** | The editor's own width and height, live | Compact, medium or expanded | None. The panel button's state is remembered for each size class |
| **Control size** | The input of the last completed contact | Compact (mouse, trackpad) or large (touch, pen) | Settings › Control size: Automatic, Compact, Large |
| **Pen behavior** | The first pen contact | Pen-only drawing turns on | Settings › Pen-only drawing, and the notice's Undo |

## Why not device templates or a mode setting

- **The device is the wrong signal.** The web build runs on every device,
  iPads take trackpads, touchscreen laptops have a mouse too, desktop windows
  get narrow, phones rotate, and a host app may give the editor only part of
  its window. Templates per device, orientation and input multiply into
  combinations nobody designs or tests.
- **A mode setting asks a question users can't answer** and can't follow
  rotation or resizing. The default would still have to be guessed, and that
  guess is the first impression.

Settings exist only to override an automatic choice that is wrong for someone.

## 1. Layout: size classes

`MainScreen` measures its own box, not the screen, with a `LayoutBuilder`
above everything that reads the result. Embedded in a 500 pt pane of a wide
host window, the editor lays out for 500 pt. `WindowSizeClass.fromSize`
(`lib/constants/window_size_class.dart`) maps that size to a class, and
`ShellProvider.windowSizeClass` holds it.

| Class | When | Layout |
| --- | --- | --- |
| **Compact** | Narrower than 600, or shorter than 480: phones in either orientation, small panes | The canvas fills the editor. A tool strip sits bottom-right: the layers and the current tool (each opens the panel on its tab) and the tool's color (opens the color picker). A brush size slider lies beside the strip, or stands on the canvas edge when the editor is wide but short. The panel opens over the canvas, one section at a time; see [Compact layout](#compact-layout) |
| **Medium** | 600 to 1099 wide: tablets in portrait, split view, narrow desktop windows | The side panel sits beside the canvas and starts as the 100 pt rail, so the canvas gets the width |
| **Expanded** | 1100 wide and up | The side panel sits beside the canvas and starts expanded at 400 pt, but never more than half the width |

The breakpoints are `AppLayout.compactWidthBreakpoint`,
`AppLayout.compactHeightBreakpoint` and `AppLayout.expandedWidthBreakpoint`.

**Full Surface Canvas** works in every class: the `Tab` key, or the shell button
cycle in the medium and expanded layouts, hides everything but the canvas.

### Compact layout

Built by `CompactLayout` (`lib/widgets/compact_layout.dart`).

- **Panel.** Two tabs, Tools and Layers, show one section at a time. In an
  editor narrower than 600 (a phone upright) the panel is a bottom sheet, in
  reach of a thumb, with the canvas undimmed above it. It opens at about half
  height; its handle and tabs drag it up, down or closed. In a wider, short
  editor (a phone on its side) it opens from the left, covering at most 85% of
  the width and never more than 400 pt plus the notch inset.
  A touch beside the panel closes it.
- **No panel button.** The tool strip's Tools and Layers buttons open the panel,
  so the toolbar has no button for it. The top-left shell button shows only in
  Full Surface Canvas, where the strip is hidden, to bring the controls back.
- **Selection.** The [selection bar](#selection-bar) lies under the tool strip,
  or beside it when the editor is wide but short.
- **Full-bleed canvas.** The canvas fills the editor from edge to edge, under
  the notch, the Dynamic Island and the home indicator, and fitting the image
  uses all of it. The toolbar floats over it: each control has its own surface,
  and a touch between them reaches the canvas.
- **Safe areas.** The toolbar, strip, slider, panel and selection controls keep
  clear of the notch, the Dynamic Island and the home indicator. The insets come from `MediaQuery.paddingOf`, which a host's
  own `SafeArea` or app bar already consumes.
- **Editing controls.** The move, scale and rotate buttons of a selection or a
  transform stay on screen, and shrink to fit across (`OverlayControlFit`).
- **Even toolbar.** In an editor narrower than 600 the toolbar's groups share
  the width with even gaps, in line with the strip and the slider at the bottom.
  All of them have the same surface and the same height.
- **Dialogs** are sheets; see [Dialogs](#4-dialogs). In a short editor the color
  wheel and the palettes sit side by side.
- **Notifications** sit under the toolbar, because the strip, the sheets and the
  keyboard all come from the bottom. In the other classes they sit at the bottom.

### Medium and expanded layouts on a phone or tablet screen

An unfolded phone and a tablet get the medium or expanded layout, on a screen
with rounded corners and insets. When the editor sees any inset
(`MediaQuery.viewPaddingOf`), the canvas is full-bleed there too, and stays so
while the editor is open: Android's immersive mode reports insets only while its
bars show, and the layout must not follow them.

- The toolbar floats as in the compact layout, and the side panel is a card
  over the canvas (`SidePanelSplitView`, `lib/widgets/side_panel_split_view.dart`).
- Fitting the image uses the full height, and the width beside the panel.
- What belongs to the canvas, such as the quick menu, a new ruler and the brush
  size ring, opens in the part the panel leaves in view.
- Controls keep clear of the insets, and at least
  `AppLayout.screenCornerClearance` from every edge: the reported insets leave
  out rounded corners. The compact layout does the same where its insets leave a
  top corner exposed, as on a folded phone with its camera to one side.

Without insets, as in a desktop window or a host's `SafeArea`, the toolbar is a
bar across the top and the canvas lies beside the panel.

### Selection bar

In the compact and medium classes (`WindowSizeClass.hasSelectionBar`) the
selection options get their own bar along the bottom of the canvas
(`SelectionBar`, `lib/widgets/selection_bar.dart`), and the toolbar keeps only
their toggle. The buttons narrow, down to 34 pt, to all stay in view, and scroll
at full size where even that is too wide. In the medium class a fitted image that
would reach under the bar ends above it while selecting, so its bottom handles
stay in reach. An expanded editor's toolbar holds them all, and drops less
important buttons before any of them scrolls out of view.

### Reference window

The reference picture floats over the canvas in every class
(`ReferenceWindow`, `lib/widgets/reference_window.dart`). It opens in the top
right corner, small enough to leave most of the canvas free, and stays inside the part of the
canvas that the panel, the strip and the insets leave free. When that part
shrinks the window moves and shrinks with it, and goes back where the artist put
it once there is room again. Its title bar, buttons and resize corner follow the
control size, so it moves and resizes with a finger as with a mouse.

### Side panel

- Expanded, the panel opens at 400 pt but never more than half the editor's
  width (`AppLayout.sidePanelExpandedWidthFactor`), so an unfolded phone keeps
  half for the artwork. A width the user drags it to is kept. Rotating or
  resizing applies the limit again, and gives that width back when it fits.
- On the rail the colors come first among the tool's options, so they stay in
  view when the editor is not tall.

### Shell Visibility Rules

Side panel visibility is explicit shell state. Only the top-left shell button,
the desktop splitter bar, the `Tab` keyboard shortcut and, in the compact
layout, the tool strip, the panel sheet's handle and the backdrop may change it. Moving to
another size class shows the state remembered for that class.

Canvas gestures, editing overlays and placement/transform gestures must
preserve the current side panel state. See
[SCENARIO_SIDE_PANEL_VISIBILITY](scenarios/SCENARIO_SIDE_PANEL_VISIBILITY.md).

### Brush Size Edge Slider

A slider on the canvas sizes the brush. It stands on the canvas edge, except in
a compact editor narrower than 600 (a phone upright), where the artwork reaches
both edges: there it lies flat along the bottom, beside the tool strip. It shows only while the
side panel's own Brush Size slider is off screen
(`ShellProvider.isFullSidePanelVisible` is false), so one size control is in
view at a time:

| Panel state | Edge slider |
| --- | --- |
| Expanded beside the canvas (medium or expanded) | Hidden: the panel has the size slider |
| Collapsed to the rail (medium or expanded) | Shown |
| Compact overlay closed | Shown |
| Compact overlay open | Hidden: the panel has the size slider |
| Full Surface Canvas | Shown |

It sits on the left edge, under a right-handed painter's free hand. The
**Brush size slider** setting (`AppPreferences.brushSizeSliderEdge`) moves it
to the right edge, or to the right of the tool strip when it lies flat. Handedness can't be detected, so this is a setting, like
the control size override. By touch, holding a finger on the
canvas opens the quick menu, whose center scrubs the size too. With a keyboard, `[` and `]` and the Ctrl+Alt
(Cmd+Opt on macOS) drag resize the brush in every layout.

### Top Toolbar Grouping Rules

Top shell toolbar controls are organized into stable domains rather than a flat list of independent buttons.

- Domains: document actions, history, selection, and viewport zoom.
- In a narrow compact editor the zoom-in and zoom-out buttons show together or not at all; a pinch does both.
- Each domain must stay inside one shared grouped surface whenever it is visible.
- Responsive compaction may remove lower-priority buttons from inside a domain, but it must not split a domain into separate standalone buttons or redistribute that domain across multiple surfaces.
- If a preserved domain still exceeds its responsive allocation, that domain may scroll horizontally inside its own grouped surface instead of forcing the overall top toolbar to overflow or ungroup adjacent domains.
- Entering selection mode may change only the selection domain contents. It must not ungroup the history, document, or zoom domains.
- A button the toolbar may drop has another way in. The main menu always lists new, open, export, rotate and flip, and the open sheet has paste.

## 2. Control size

Two profiles in `AppInteractionProfiles` size every control:

| | **Compact** (`mouse`) | **Large** (`touch`) |
| --- | --- | --- |
| Icons | 18 pt | 24 pt |
| Buttons with a label | 36 pt high | 48 pt high |
| Icon buttons, fields, menu and list rows, switches | at least 28 pt | at least 44 pt |
| Icon buttons and switches on the side panel's rail | at least 22 pt | at least 40 pt wide, 30 pt high |
| Sliders | 30 pt high | 44 pt high |
| Corner handles of a selection or transform | 20 pt | 28 pt |
| Gradient handles | 20 pt, answering within 28 pt | 28 pt, answering within 44 pt |
| Text of a control, of its explanation | 14, 10 | 16, 13 |

Compact matches native desktop toolbars; large fits a finger. A pen uses large
too, so lifting the pen to pinch-zoom with two fingers resizes nothing.

These are the sizes a control answers at. What it draws may be smaller, as with
the quick menu's colors and the rail's switches: the space around it belongs to
it too.

The input switches only when a contact completes anywhere in the editor
(`InputContactListener`): a lifted finger, pen or mouse button. Hovering,
scrolling and pinching never switch it, and nothing resizes under a pointer
that is still down. Before any contact, iOS and Android start large and
desktops start compact.

The Control size setting is stored in `AppPreferences.controlSize`.
`provideEditorControllerScopes` keeps `ShellProvider.controlSize` in step with
it and publishes the resolved profile as an `InteractionDensity`, so pages,
dialogs and an embedding host's routes follow it too.

## 3. Pen behavior

At the first pen contact, the editor turns on pen-only drawing: the pen
draws, and fingers pan, zoom, rotate and tap to undo. A notice says so and
offers Undo. This happens once per install. If the user turns pen-only
drawing off, it stays off.

## 4. Dialogs

Every dialog is an `AppDialog` (`lib/widgets/app_dialog.dart`), opened by one of
two functions. Which one depends on what the dialog is for, never on the device:

| | **Form**: `showAppDialog` | **Adjustment**: `showAppAdjustment` |
| --- | --- | --- |
| For | Asking before something happens: a name, a size, a file, a confirmation | Changing what the canvas shows, or how the next stroke looks: a color, a size, a pattern, an effect |
| Behind it | The canvas, dimmed | The canvas, undimmed |
| Compact | A sheet from the bottom | A sheet from the bottom |
| Medium and expanded | A card in the middle | A card low over the canvas |
| Left without a button | Changes nothing | Keeps what the user sees |

- **Leaving.** Tapping outside, dragging a sheet down by its handle or title, and
  the system's back gesture all do the same. Cancel, where there is one, and the
  Escape key always give the changes up.
- **Buttons.** Destructive, then Cancel, then the button that finishes, which is
  the only filled one and is named after what it does. The ✕ and ✓ over the
  canvas follow the same order. On a sheet the buttons share the full width; in a
  short editor they join the title row. Labels too long to sit side by side
  stack, in the same order.
- **Title.** Every dialog says what it is for. The switch or the value of the
  whole feature sits at the end of the title row, and no control repeats the
  title.
- **Room.** Content scrolls between the title and the buttons, which stay in
  view, and the whole dialog rises above the on-screen keyboard.
- **One step.** What fits in a panel row is edited in the row. A row gets a
  settings button, which opens a dialog, only when there is more than fits. The
  rail has room for a button only, so there it opens the dialog.

A full page (`AppPageScaffold`) is for the settings and what belongs to the app,
not the drawing.

## 5. Components

One widget for each job, so a control looks and behaves the same everywhere:

| Job | Widget |
| --- | --- |
| Turn one thing on or off | `AppSwitch`; the name beside it toggles it too |
| Choose between two or three things | `AppSegmentedControl`: a switch would hide what its other side means |
| Choose from a longer list | `AppDropdown` in a form, `showAppMenuBelow` from a button |
| Set an amount | `AppSlider`: drag along it, or tap a point on it. A screen reader steps it up and down |
| An action with an icon only | `AppButtonIcon`, always with a tooltip. A mouse shows it on hover, a finger by holding (not in a layer row, where holding drags the layer), and screen readers read it |
| Show and change a color among icon buttons | `ColorChipButton` |
| Buttons floating over the canvas | `buildToolbarSurface` with `buildToolbarIconButton` |
| Say what happened | `AppNotificationOverlay` |

Corners are `AppRadius.large` on surfaces (sheets, cards, toolbars) and
`AppRadius.medium` on what sits inside them (buttons, fields, menus, rows).

### Colors

These colors of `AppColors` mean the same in the panel, in dialogs and over the
canvas:

| Color | Means | Used on |
| --- | --- | --- |
| `activeFill`, the darker blue | On, or finishes | What has white on it: filled buttons, switches, the picked segment, the filled part of a slider |
| `selected`, the lighter blue | Selected or on | Icons and outlines: the current tool, the current layer, a locked transparency |
| `layerHiddenWarning`, light red | This layer can't be seen or painted | The hidden and locked icons of a layer |
| `unsavedChangesIndicator`, orange | There is work to save | The main menu's button and its Save row |
| `buttonDanger` and `dangerFill`, red | Gives up or deletes | The ✕ over the canvas; the filled button that deletes |

- White text on a fill needs a contrast of at least 4.5:1, and an icon at least
  3:1 with what is behind it. `test/constants/app_colors_contrast_test.dart`
  checks the colors above.
- A button that does nothing now is drawn at `AppVisual.disabled`.

### Icons

The icons follow the conventions of Apple's apps, so most need no learning: a
folder opens, a tray with an arrow down saves and with an arrow up shares, a page
with a plus is a new document, scissors cut, a bin deletes, three sliders open
the options of a tool and a gear the settings of the app.

- **One meaning each.** An icon stands for one thing everywhere, and `AppIcon`
  names it after that, not after what it looks like. `test/models/app_icon_test.dart`
  checks it. A command owns its icon once, in `AppCommand`, `SelectionCommand` or
  `LayerAction`.
- **One style.** A 24 pt grid with the drawing inside 18 to 20 of it, lines of
  1.7 with round ends, and fills only for what is solid, on, or in front. Every
  file in `lib/assets/icons/` starts with the same `<svg>` tag.
- **Drawn for fPaint.** Apple licenses its SF Symbols for apps on its own
  platforms only, and fPaint runs on six: never copy or trace one.

## 6. Haptics

A haptic confirms what the hand did where the eye may miss it, usually because
the finger covers it. Every one goes through `performHaptic`
(`lib/helpers/haptics.dart`) with one of three strengths:

| Strength | Means | Played when |
| --- | --- | --- |
| **Tick** | One notch passed | A drag crosses a scale, rotation or tolerance step; a held pointer moves onto another quick menu slot; the layer picker picks a layer |
| **Light** | A small action done, or the end of the travel | A two- or three-finger tap undoes or redoes; a dragged layer is dropped in its new place; the brush size slider reaches either end |
| **Medium** | Something caught | Holding a finger opens the quick menu; a held stroke becomes a shape; the view, the ruler or the symmetry axis lands on a snap; a selection becomes square; a layer is picked up |

- A snap plays once, on arrival, and stays quiet while the drag rests on it.
- A plain button, switch or menu row has none: the control's own change
  confirms the press. Neither does what the user didn't do, such as a finished
  export.
- Phones play the three strengths. A Mac with a Force Touch trackpad plays its
  one alignment tap for all of them. Other devices, iPads among them, play
  nothing, so a haptic never is the only sign of anything.
- Never call Flutter's `HapticFeedback` directly: it does nothing on macOS.

## Embedding

All three axes live in package code. A host that provides the editor scopes
and shows `MainScreen` gets them without wiring anything: the layout follows
the pane the host gives the editor, and control size and pen behavior follow
the input. A host that wants to fix these settings without asking the user
calls `AppPreferences.setControlSize` or
`AppPreferences.setBrushSizeSliderEdge` (persisted), or sets
`ShellProvider.controlSize` (this session only).

## Rules for new UI

- Key layout decisions off `ShellProvider.windowSizeClass`, never off
  `Platform`, `defaultTargetPlatform` or the screen size from `MediaQuery`.
- Size controls from the interaction profile
  (`ShellProvider.interactionLayoutProfile` or `InteractionDensity.of`).
- Open dialogs with `showAppDialog` or `showAppAdjustment` and build them with
  `AppDialog`; they pick the sheet or the card.
- Don't add a mode toggle, and don't make a capability reachable in only one
  size class.
- Give a gesture that snaps, catches or opens something a haptic from the
  [table](#6-haptics), and cover it in `test/widgets/gesture_haptics_test.dart`.
- An on-canvas control that repeats a panel option shows only while
  `ShellProvider.isFullSidePanelVisible` is false, as the brush size edge
  slider does, so each option has one control in view.
- Cover a layout change in all three classes and inside a narrow host pane,
  as `test/main_screen_adaptive_layout_test.dart` does.
