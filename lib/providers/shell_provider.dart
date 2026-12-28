// ignore: fcheck_dead_code
// ShellProvider is public API: members kept for hosts written against earlier
// versions (deviceSizeSmall, syncDeviceSizeSmall) have no caller in lib/.
// Imports
import 'dart:core';

import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart' show PointerDeviceKind;
import 'package:flutter/widgets.dart';
import 'package:fpaint/constants/constants.dart';
import 'package:fpaint/models/canvas_resize.dart';
import 'package:fpaint/models/compact_panel_section.dart';
import 'package:fpaint/providers/app_preferences.dart';
import 'package:fpaint/providers/inherited_provider.dart';

// Exports
export 'package:fpaint/models/canvas_resize.dart';
export 'package:fpaint/models/compact_panel_section.dart';

/// Defines the different modes for the application shell.
enum ShellMode {
  /// The shell is completely hidden.
  hidden,

  /// The shell is in a minimal state, showing only essential elements.
  minimal,

  /// The shell is in a full state, showing all available elements.
  full,
}

/// Manages the state and behavior of the application shell.
///
/// This class is a [ChangeNotifier] that provides access to various properties
/// related to the application shell, such as the current [ShellMode], whether the
/// side panel is expanded, and whether the menu is visible. It also provides
/// methods for updating these properties and notifying listeners of any changes.
class ShellProvider extends ChangeNotifier {
  final ChangeNotifier _mainScreenLayoutNotifier = ChangeNotifier();
  final ChangeNotifier _sidePanelExpandedNotifier = ChangeNotifier();
  final ChangeNotifier _canvasFitRequestNotifier = ChangeNotifier();

  /// Retrieves the [ShellProvider] instance from the given [BuildContext].
  ///
  /// The [listen] parameter determines whether the widget should rebuild when the
  /// [ShellProvider]'s state changes.
  static ShellProvider of(
    BuildContext context, {
    bool listen = false,
  }) => InheritedControllerScope.of<ShellProvider>(context, listen: listen);

  /// Returns [ShellProvider] when found in the tree, otherwise null.
  static ShellProvider? maybeOf(
    BuildContext context, {
    bool listen = false,
  }) => InheritedControllerScope.maybeOf<ShellProvider>(context, listen: listen);

  //=============================================================================
  /// Notifies all listeners that the model has been updated.
  /// This method should be called whenever the state of the model changes
  /// to ensure that any UI components observing the model are updated.
  void update() {
    notifyListeners();
  }

  /// The name of the loaded file.
  String loadedFileName = '';

  /// Whether the editor runs embedded inside a host app instead of fPaint's
  /// own shell. The About box then leaves out what belongs to the standalone
  /// app: its updates and the platforms it is available on. Set once by the
  /// host when constructing the provider.
  bool isEmbedded = false;

  WindowSizeClass _windowSizeClass = WindowSizeClass.expanded;

  /// How much room the editor has: decides where its panels go. [MainScreen]
  /// derives it from its own laid-out size, so it follows rotation, window
  /// resizing and the pane a host app gives the embedded editor.
  WindowSizeClass get windowSizeClass => _windowSizeClass;

  /// Sets [windowSizeClass] and rebuilds the shell layout when it changes.
  set windowSizeClass(WindowSizeClass value) {
    if (_windowSizeClass == value) {
      return;
    }
    _windowSizeClass = value;
    _notifyLayoutChanged();
  }

  /// Synchronizes [windowSizeClass] during layout without notifying listeners
  /// then; a change is announced after the frame, for listeners outside the
  /// layout pass that measured it.
  void syncWindowSizeClass(WindowSizeClass value) {
    if (_windowSizeClass == value) {
      return;
    }
    _windowSizeClass = value;
    WidgetsBinding.instance.addPostFrameCallback((_) => _notifyLayoutChanged());
  }

  /// Whether the editor uses the compact layout ([WindowSizeClass.compact]).
  ///
  /// Kept for hosts written against earlier versions; [windowSizeClass] is
  /// the full answer.
  bool get deviceSizeSmall => _windowSizeClass == WindowSizeClass.compact;

  /// Switches between the compact and expanded layouts.
  ///
  /// Kept for hosts written against earlier versions; prefer
  /// [windowSizeClass]. Setting the value it already has changes nothing.
  set deviceSizeSmall(bool value) {
    if (deviceSizeSmall == value) {
      return;
    }
    windowSizeClass = value ? WindowSizeClass.compact : WindowSizeClass.expanded;
  }

  /// Synchronizes the compact flag without notifying listeners.
  ///
  /// Kept for hosts written against earlier versions; prefer
  /// [syncWindowSizeClass].
  void syncDeviceSizeSmall(bool value) {
    if (deviceSizeSmall == value) {
      return;
    }
    _windowSizeClass = value ? WindowSizeClass.compact : WindowSizeClass.expanded;
  }

  /// The canvas auto placement setting.
  CanvasAutoPlacement canvasPlacement = CanvasAutoPlacement.fit;

  /// Listenable used by [MainView] to re-run its layout builder when a canvas
  /// fit is requested, without rebuilding the rest of the shell.
  Listenable get canvasFitRequestListenable => _canvasFitRequestNotifier;

  /// Requests the canvas to auto-fit within the viewport on the next frame.
  ///
  /// Centralizes the pattern of setting [canvasPlacement] to
  /// [CanvasAutoPlacement.fit] and notifying listeners so the
  /// [MainView] layout builder re-centres / re-scales the canvas.
  void requestCanvasFit() {
    canvasPlacement = CanvasAutoPlacement.fit;
    _canvasFitRequestNotifier.notifyListeners();
    update();
  }

  /// Requests a fit and schedules the follow-up viewport repaint.
  ///
  /// [MainView] performs the fit in the next layout pass, so the repaint has to
  /// wait for that frame. Both the zoom-value button and the fit shortcut go
  /// through here so the two cannot drift apart.
  void requestCanvasFitAndRepaint(VoidCallback repaintViewport) {
    requestCanvasFit();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      repaintViewport();
    });
  }

  InteractionInputModality _interactionInputModality = defaultInteractionInputModality(defaultTargetPlatform);

  /// Current dominant input modality used to scale interactive controls.
  InteractionInputModality get interactionInputModality => _interactionInputModality;

  /// Sets [interactionInputModality] and notifies listeners only on change.
  set interactionInputModality(InteractionInputModality value) {
    if (_interactionInputModality == value) {
      return;
    }
    _interactionInputModality = value;
    update();
  }

  /// Records the input that just finished a deliberate contact (a tap, click
  /// or stroke) as the dominant one.
  ///
  /// Only completed contacts count: hovering, scrolling and pinching never
  /// change it, so the controls do not resize under a passing pointer or in
  /// the middle of a gesture.
  void registerPointerContact(PointerDeviceKind kind) {
    interactionInputModality = interactionInputModalityForPointer(kind);
  }

  ControlSize _controlSize = ControlSize.automatic;

  /// The control-size setting: follow [interactionInputModality], or keep one
  /// size. Persisted by [AppPreferences.controlSize], which the editor's
  /// scopes keep this in step with.
  ControlSize get controlSize => _controlSize;

  /// Sets [controlSize] and notifies listeners only on change.
  set controlSize(ControlSize value) {
    if (_controlSize == value) {
      return;
    }
    _controlSize = value;
    update();
  }

  /// Synchronizes [controlSize] without notifying listeners, for adopting the
  /// persisted setting while the tree builds, before anything reads it.
  void syncControlSize(ControlSize value) {
    _controlSize = value;
  }

  /// Resolved interaction layout profile for [controlSize] and the active
  /// [interactionInputModality].
  InteractionLayoutProfile get interactionLayoutProfile =>
      AppInteractionProfiles.resolve(_controlSize, _interactionInputModality);

  //=============================================================================
  // Shell
  ShellMode _shellMode = ShellMode.full;

  /// The current shell mode.
  ShellMode get shellMode => _shellMode;

  /// Listenable used by MainScreen layout that depends on shell visibility state.
  Listenable get mainScreenLayoutListenable => _mainScreenLayoutNotifier;

  /// Sets the current shell mode.
  set shellMode(ShellMode value) {
    if (_shellMode == value) {
      return;
    }
    _shellMode = value;
    _mainScreenLayoutNotifier.notifyListeners();
    update();
  }

  /// Whether the side panel is expanded, remembered for each size class: a
  /// tablet turned from landscape to portrait finds the rail it last left
  /// there, and the open panel again when turned back. Medium starts
  /// collapsed to give the canvas the width; the compact overlay always shows
  /// the full panel.
  final Map<WindowSizeClass, bool> _sidePanelExpandedBySizeClass = <WindowSizeClass, bool>{
    WindowSizeClass.compact: true,
    WindowSizeClass.medium: false,
    WindowSizeClass.expanded: true,
  };

  /// Gets whether the side panel is expanded in the current size class.
  bool get isSidePanelExpanded => _sidePanelExpandedBySizeClass[_windowSizeClass]!;

  /// Listenable used by side-panel UI that only depends on expansion state.
  Listenable get sidePanelExpandedListenable => _sidePanelExpandedNotifier;

  /// Sets whether the side panel is expanded in the current size class.
  set isSidePanelExpanded(bool value) {
    if (isSidePanelExpanded == value) {
      return;
    }
    _sidePanelExpandedBySizeClass[_windowSizeClass] = value;
    _mainScreenLayoutNotifier.notifyListeners();
    _sidePanelExpandedNotifier.notifyListeners();
    update();
  }

  //=============================================================================
  // SidePanel Expanded/Collapsed
  bool _showMenu = false;

  /// Gets whether the menu is visible.
  bool get showMenu => _showMenu;

  /// Sets whether the menu is visible.
  set showMenu(bool value) {
    _showMenu = value;
    _mainScreenLayoutNotifier.notifyListeners();
    update();
  }

  CompactPanelSection _compactPanelSection = CompactPanelSection.tools;

  /// The section the compact layout's panel shows, kept while it is closed so
  /// the menu button reopens it where it was.
  CompactPanelSection get compactPanelSection => _compactPanelSection;

  /// Opens the compact layout's panel on [section], or switches to it when the
  /// panel is already open.
  void openCompactPanel(CompactPanelSection section) {
    _compactPanelSection = section;
    showMenu = true;
  }

  /// Whether the full side panel, with the active tool's options, is on
  /// screen: the open overlay in the compact layout, or the expanded panel
  /// beside the canvas in the medium and expanded layouts. An on-canvas
  /// control that repeats a panel option, such as the brush size edge
  /// slider, steps aside while it is.
  bool get isFullSidePanelVisible {
    if (_shellMode == ShellMode.hidden) {
      return false;
    }
    if (_windowSizeClass == WindowSizeClass.compact) {
      return _showMenu;
    }
    return isSidePanelExpanded;
  }

  /// Rebuilds the shell layout, and the panel, after a size-class change.
  void _notifyLayoutChanged() {
    _mainScreenLayoutNotifier.notifyListeners();
    _sidePanelExpandedNotifier.notifyListeners();
    update();
  }

  @override
  void dispose() {
    _mainScreenLayoutNotifier.dispose();
    _sidePanelExpandedNotifier.dispose();
    _canvasFitRequestNotifier.dispose();
    super.dispose();
  }
}

/// The input a device most likely starts with, before any pointer has been
/// seen: touch on phones and tablets, so they never open with desktop-dense
/// controls, and mouse on desktop.
InteractionInputModality defaultInteractionInputModality(TargetPlatform platform) {
  return switch (platform) {
    TargetPlatform.iOS || TargetPlatform.android || TargetPlatform.fuchsia => InteractionInputModality.touch,
    TargetPlatform.macOS || TargetPlatform.windows || TargetPlatform.linux => InteractionInputModality.mouse,
  };
}

/// The input modality a completed contact by a [kind] pointer stands for.
InteractionInputModality interactionInputModalityForPointer(PointerDeviceKind kind) {
  return switch (kind) {
    PointerDeviceKind.touch => InteractionInputModality.touch,
    PointerDeviceKind.stylus || PointerDeviceKind.invertedStylus => InteractionInputModality.pen,
    PointerDeviceKind.mouse ||
    PointerDeviceKind.trackpad ||
    PointerDeviceKind.unknown => InteractionInputModality.mouse,
  };
}
