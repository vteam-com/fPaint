import 'dart:async';
import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/gestures.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:fpaint/constants/constants.dart';
import 'package:fpaint/helpers/drawing_assist_settings.dart';
import 'package:fpaint/helpers/freehand_assist_session.dart';
import 'package:fpaint/helpers/multi_finger_tap_detector.dart';
import 'package:fpaint/helpers/platform_modifiers.dart';
import 'package:fpaint/helpers/quick_menu_geometry.dart';
import 'package:fpaint/helpers/quick_shape.dart';
import 'package:fpaint/helpers/smudge_helper.dart';
import 'package:fpaint/helpers/trackpad_pressure.dart';
import 'package:fpaint/helpers/transform_helper.dart';
import 'package:fpaint/helpers/viewport_transform_helper.dart';
import 'package:fpaint/l10n/app_localizations.dart';
import 'package:fpaint/l10n/app_localizations_x.dart';
import 'package:fpaint/models/fill_model.dart';
import 'package:fpaint/models/quick_menu_model.dart';
import 'package:fpaint/models/quick_menu_slot.dart';
import 'package:fpaint/models/ruler_stroke_lock.dart';
import 'package:fpaint/models/selector_model.dart';
import 'package:fpaint/models/text_object.dart';
import 'package:fpaint/models/tool_kind.dart';
import 'package:fpaint/models/user_action_drawing.dart';
import 'package:fpaint/providers/app_preferences.dart';
import 'package:fpaint/providers/app_provider.dart';
import 'package:fpaint/providers/gesture_feedback_controller.dart';
import 'package:fpaint/providers/shell_provider.dart';
import 'package:fpaint/widgets/gesture_feedback_banner.dart';
import 'package:fpaint/widgets/locked_layer_guard.dart';
import 'package:fpaint/widgets/material_free.dart';
import 'package:fpaint/widgets/text_editor_dialog.dart';

part 'canvas_gesture_handler_drawing_assist.dart';
part 'canvas_gesture_handler_eyedropper.dart';
part 'canvas_gesture_handler_multi_touch.dart';
part 'canvas_gesture_handler_quick_menu.dart';
part 'canvas_gesture_handler_rotation.dart';
part 'canvas_gesture_handler_state_methods.dart';
part 'canvas_tool_gestures.dart';

/// Handles pointer, pan, and zoom gestures over the canvas widget tree.
class CanvasGestureHandler extends StatefulWidget {
  const CanvasGestureHandler({
    super.key,
    required this.child,
  });

  final Widget child;

  @override
  State<CanvasGestureHandler> createState() => _CanvasGestureHandlerState();
}

class _CanvasGestureHandlerState extends State<CanvasGestureHandler> {
  /// The tool gesture the active pointer started, or null when it started none
  /// (a pre-empting chord, picker or eyedropper, or a refused stroke).
  _ToolGesture? _activeGesture;
  int _activePointerId = -1;
  final List<int> _activePointers = <int>[];

  /// Screen-space anchor of a hold-modifiers-and-drag brush resize. Non-null
  /// only while that gesture is active; horizontal distance from here drives the
  /// live size.
  Offset? _brushSizeDragAnchorScreen;

  /// Brush size captured when the resize drag began, so the drag is absolute
  /// (distance from the anchor) rather than accumulating rounding per step.
  double _brushSizeDragStartSize = AppDefaults.brushSize;

  /// Recognizes two-finger (undo) and three-finger (redo) taps.
  final MultiFingerTapDetector _fingerTaps = MultiFingerTapDetector();

  /// StreamLine and QuickShape for the active freehand stroke, created on
  /// first pointer use (see [_freehandAssist]).
  FreehandAssistSession? _freehandAssistSession;

  /// The banner confirming an assist ("Undo", "Ellipse").
  final GestureFeedbackController _gestureFeedback = GestureFeedbackController();

  /// Whether the current gesture's twist has cleared the dead zone.
  bool _hasGestureTwistEngaged = false;

  /// Whether the active right-drag rotates the view rather than panning it.
  bool _isMouseRotateDrag = false;
  Offset? _lastMultiTouchFocalPoint;
  double _lastScaleDistance = 0.0;
  Offset? _lastSelectionTapCanvasPosition;
  Duration? _lastSelectionTapTimestamp;

  /// Angle between the two controlling touch contacts on the previous update.
  double? _lastTouchContactAngle;

  /// Absolute trackpad gesture rotation seen on the previous update.
  double _lastTrackpadRotation = 0;
  final Set<int> _multiTouchPointersMoved = <int>{};
  int _panningPointerId = -1;

  /// Raw gesture twist accumulated so far, including the part still absorbed
  /// by the rotation dead zone.
  double _pendingGestureTwist = 0;
  PointerDownEvent? _pendingTouchDownEvent;
  final Map<int, Offset> _pointerPositions = <int, ui.Offset>{};

  /// The selector math mode active before a modifier-key override was applied.
  /// Non-null only during a modifier-driven selection gesture.
  SelectorMath? _previousSelectorMath;

  /// Where a lone finger went down; the quick-menu hold cancels once it moves
  /// past the draw slop from here.
  Offset? _quickMenuHoldOrigin;

  /// Fires the touch-and-hold that opens the quick menu.
  Timer? _quickMenuHoldTimer;

  /// Pointer that opened the quick menu and is still down, or -1 for none.
  int _quickMenuPointer = -1;

  /// Fades out the live angle readout once twisting stops.
  Timer? _rotationHudTimer;

  /// The ruler edge the active stroke follows, or null while it is drawn
  /// freely. Captured when the stroke starts and dropped when it ends.
  RulerStrokeLock? _rulerLock;

  /// Where the current right-button press went down; null once it has moved
  /// far enough to be a pan rather than a click.
  Offset? _secondaryPressPosition;

  /// Canvas-space sample anchor re-sampled / re-previewed on every drag step.
  Offset? _toleranceDragAnchorCanvas;

  /// Screen-space anchor of the sample tap; horizontal drag distance from here
  /// drives the live tolerance. Non-null only during a tolerance-drag gesture.
  Offset? _toleranceDragAnchorScreen;

  /// Last tolerance applied during the drag, to skip redundant re-runs.
  int? _toleranceDragLastApplied;

  /// Whether the active tolerance-drag gesture samples all visible layers.
  bool _toleranceDragSampleAllLayers = false;

  /// Tolerance captured when the tolerance-drag gesture began.
  int _toleranceDragStartTolerance = AppDefaults.tolerance;
  bool _viewportRepaintScheduled = false;
  @override
  void dispose() {
    _rotationHudTimer?.cancel();
    _quickMenuHoldTimer?.cancel();
    // Never created if the canvas was never touched; creating it here would
    // look up an inherited provider from a deactivated element.
    _freehandAssistSession?.dispose();
    _gestureFeedback.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final AppProvider appProvider = AppProvider.of(context, listen: false);
    final AppPreferences appPreferences = AppPreferences.of(context);
    final ShellProvider shellProvider = ShellProvider.of(context);

    return Stack(
      fit: StackFit.passthrough,
      children: <Widget>[
        _buildPointerListener(appProvider, appPreferences, shellProvider),
        _buildGestureFeedbackBanner(),
      ],
    );
  }

  /// The drawing-assist settings: the scoped [AppPreferences] the Settings
  /// page writes to, read at each use, never a copy that an embedding app's
  /// own [AppProvider] preferences could hold apart from it.
  DrawingAssistSettings get _assistSettings => AppPreferences.of(context);

  /// The pointer listener that turns raw input into canvas gestures, wrapped
  /// in the tool cursor.
  Widget _buildPointerListener(
    AppProvider appProvider,
    AppPreferences appPreferences,
    ShellProvider shellProvider,
  ) {
    return ListenableBuilder(
      // Rebuild only the cursor wrapper when the tool / selector mode changes,
      // keeping the (expensive) Listener gesture subtree built once.
      listenable: appProvider.toolOptionsRepaintListenable,
      builder: (BuildContext _, Widget? listenerChild) {
        return MouseRegion(
          cursor: _canvasCursor(appProvider),
          onExit: (PointerExitEvent _) {
            if (_activePointerId == -1 && appProvider.brushSizePreviewPosition != null) {
              appProvider.hideDrawingToolPreview();
            }
          },
          child: listenerChild,
        );
      },
      child: Listener(
        onPointerSignal: (PointerSignalEvent event) {
          _registerInputModality(shellProvider, event.kind);
          if (event is PointerScrollEvent) {
            if (appProvider.isBrushSizeDragModifierPressed) {
              // Ctrl+Alt (or Cmd+Opt on macOS) + mouse wheel resizes the brush
              // instead of zooming the canvas: scroll up to grow, down to
              // shrink, with the size HUD ring previewing at the pointer.
              _updateBrushSizeFromWheelScroll(appProvider, event);
            } else {
              _handleUserScalingTheCanvas(
                shellProvider,
                appProvider,
                event.localPosition,
                exp(-event.scrollDelta.dy / AppInteraction.mouseWheelZoomScrollPixels),
              );
            }
          } else {
            if (event is PointerScaleEvent) {
              _handleUserScalingTheCanvas(
                shellProvider,
                appProvider,
                event.localPosition,
                event.scale,
              );
            }
          }
        },
        onPointerHover: (PointerHoverEvent event) {
          _registerInputModality(shellProvider, event.kind);
          if (_activePointerId != -1 || !_supportsHoverPreview(event.kind)) {
            return;
          }

          appProvider.lastPointerPosition = event.localPosition;

          if (appProvider.layerPickerPosition != null) {
            appProvider.layerPickerPosition = event.localPosition;
            appProvider.repaintMainView();
            return;
          }

          if (appProvider.moveActiveEyeDrop(event.localPosition) != null) {
            appProvider.repaintMainView();
            return;
          }

          if (_shouldShowDrawingToolPreview(appProvider) && !appProvider.hasActiveTransformOverlay) {
            _updateDrawingToolPreview(appProvider, event.localPosition);
            return;
          }

          if (appProvider.brushSizePreviewPosition != null) {
            appProvider.hideDrawingToolPreview();
          }
        },
        onPointerPanZoomStart: (PointerPanZoomStartEvent _) {
          shellProvider.interactionInputModality = InteractionInputModality.mouse;
          _lastTrackpadRotation = 0;
          _resetGestureTwist();
        },
        onPointerPanZoomUpdate: (PointerPanZoomUpdateEvent event) {
          _registerInputModality(shellProvider, event.kind);
          // Trackpad rotation arrives as an absolute angle for the gesture, so
          // it is differenced into a per-update delta.
          final double rotationDelta = event.rotation - _lastTrackpadRotation;
          _lastTrackpadRotation = event.rotation;
          final bool didRotate = _applyGestureTwist(
            appProvider,
            shellProvider,
            rotationDelta,
            event.localPosition,
          );

          if (event.scale == 1) {
            // Panning
            _handleUserPanningTheCanvas(
              shellProvider,
              appProvider,
              event.panDelta,
            );
          } else {
            // Scaling
            _handleUserScalingTheCanvas(
              shellProvider,
              appProvider,
              event.localPosition,
              event.scale,
            );
          }

          if (didRotate) {
            _scheduleViewportRepaint(appProvider);
          }
        },
        onPointerPanZoomEnd: (PointerPanZoomEndEvent _) {
          _lastTrackpadRotation = 0;
          _resetGestureTwist();
        },
        onPointerDown: (PointerDownEvent event) {
          _registerInputModality(shellProvider, event.kind);
          if (event.kind == PointerDeviceKind.touch) {
            // A centered brush-size preview may still be visible from a recent
            // size adjustment. Clear it as soon as touch navigation begins so
            // it cannot flash between the first and second pinch contacts.
            appProvider.hideDrawingToolPreview();
            _fingerTaps.down(event.pointer, event.localPosition, event.timeStamp);
            _pointerPositions[event.pointer] = event.localPosition;
            if (!_activePointers.contains(event.pointer)) {
              _activePointers.add(event.pointer);
            }
            _updateQuickMenuHoldForTouchDown(appProvider, event);

            if (_activePointers.length >= AppMath.pair) {
              if (_activePointers.length == AppMath.pair) {
                if (_activePointerId != -1) {
                  _cancelActiveTouchInteraction(appProvider);
                }
                _seedMultiTouchBaseline();
                _resetGestureTwist();
                _multiTouchPointersMoved.clear();
                appProvider.layers.beginInteractiveViewportChange();
              }
              _pendingTouchDownEvent = null;
              appProvider.hideDrawingToolPreview();
            } else {
              if (event.buttons == 1 && !appPreferences.penOnlyDrawing) {
                _pendingTouchDownEvent = event;
              }
            }
          } else {
            // A pen landing means any resting finger is a palm, not a hold
            // (nor a finger tap).
            _cancelQuickMenuHold();
            _fingerTaps.cancel();
            if (_startQuickMenuFromStylusButton(appProvider, event)) {
              return;
            }
            if (event.kind == PointerDeviceKind.mouse && event.buttons == kSecondaryMouseButton) {
              _panningPointerId = event.pointer;
              _secondaryPressPosition = event.localPosition;
              // A mouse cannot twist, so Shift turns the existing right-drag
              // navigation gesture into a rotate.
              _isMouseRotateDrag = HardwareKeyboard.instance.isShiftPressed;
              _resetGestureTwist();
              return;
            }
            _handlePointerStart(appProvider, event);
          }
        },
        onPointerMove: (PointerMoveEvent event) {
          _registerInputModality(shellProvider, event.kind);
          if (_trackQuickMenuPointer(appProvider, event)) {
            return;
          }
          if (event.kind == PointerDeviceKind.touch) {
            _pointerPositions[event.pointer] = event.localPosition;
            _fingerTaps.move(event.pointer, event.localPosition);
            _cancelQuickMenuHoldIfMoved(event);

            if (_shouldProcessMultiTouchUpdate(event.pointer)) {
              _handleMultiTouchUpdate(
                appProvider,
                shellProvider,
              );
              _multiTouchPointersMoved.clear();
            } else {
              if (event.buttons == 1 && !appPreferences.penOnlyDrawing) {
                final PointerDownEvent? pendingTouchDownEvent = _pendingTouchDownEvent;
                if (pendingTouchDownEvent != null && pendingTouchDownEvent.pointer == event.pointer) {
                  if ((event.localPosition - pendingTouchDownEvent.localPosition).distance <
                      AppInteraction.singleTouchDrawSlop) {
                    return;
                  }
                  _pendingTouchDownEvent = null;
                  _handlePointerStart(appProvider, pendingTouchDownEvent);
                }
                _handlePointerMove(appProvider, event);
              }
            }
          } else {
            if (_panningPointerId == event.pointer) {
              _forgetSecondaryClickIfMoved(event.localPosition);
              if (_isMouseRotateDrag) {
                _handleMouseRotateDrag(appProvider, shellProvider, event);
                return;
              }
              _handleUserPanningTheCanvas(
                shellProvider,
                appProvider,
                event.delta,
              );
              return;
            }
            _handlePointerMove(appProvider, event);
          }
        },
        onPointerUp: (PointerUpEvent event) {
          if (_releaseQuickMenuPointer(appProvider, event, pickHighlighted: true)) {
            return;
          }
          if (event.kind == PointerDeviceKind.touch) {
            final bool wasMultiTouch = _releaseTouchPointer(appProvider, event.pointer);
            if (wasMultiTouch) {
              _pendingTouchDownEvent = null;
            } else {
              final PointerDownEvent? pendingTouchDownEvent = _pendingTouchDownEvent;
              if (pendingTouchDownEvent != null && pendingTouchDownEvent.pointer == event.pointer) {
                _pendingTouchDownEvent = null;
                _handlePointerStart(appProvider, pendingTouchDownEvent);
              }
              _handlePointerEnd(appProvider, event);
            }
            final int tapFingers = _fingerTaps.up(event.pointer, event.timeStamp);
            if (tapFingers > AppMath.zero) {
              _handleFingerTap(appProvider, tapFingers);
            }
          } else {
            if (_panningPointerId == event.pointer) {
              _openQuickMenuOnSecondaryClick(appProvider, event.localPosition);
              _endSecondaryPan();
              return;
            }
            _handlePointerEnd(appProvider, event);
          }
        },
        onPointerCancel: (PointerCancelEvent event) {
          if (_releaseQuickMenuPointer(appProvider, event, pickHighlighted: false)) {
            return;
          }
          if (event.kind == PointerDeviceKind.touch) {
            _fingerTaps
              ..cancel()
              ..up(event.pointer, event.timeStamp);
            _pendingTouchDownEvent = null;
            final bool wasMultiTouch = _releaseTouchPointer(appProvider, event.pointer);
            if (!wasMultiTouch && _activePointerId == event.pointer) {
              _cancelActiveTouchInteraction(appProvider);
            }
            // Release a tolerance pointer lock so a cancelled touch cannot leave
            // the cursor hidden for a later mouse user.
            appProvider.endTolerancePointerLock();
          } else {
            if (_panningPointerId == event.pointer) {
              _secondaryPressPosition = null;
              _endSecondaryPan();
              return;
            }
            _handlePointerEnd(appProvider, event);
          }
        },
        child: widget.child,
      ),
    );
  }

  /// The cursor shown over the canvas for the active tool.
  ///
  /// The Edge Detection (magic wand) selector uses a crosshair to signal
  /// "click a point to sample a color region"; every other tool defers to the
  /// default cursor (and to any overlay handles layered above the canvas).
  MouseCursor _canvasCursor(AppProvider appProvider) {
    // A horizontal tolerance drag pins the pointer at its start: hide the OS
    // cursor so it does not appear to wander across the canvas while scrubbing.
    if (appProvider.isTolerancePointerLocked) {
      return SystemMouseCursors.none;
    }
    return appProvider.isWandSelectionActive ? SystemMouseCursors.precise : MouseCursor.defer;
  }

  /// The freehand assist session, created on first use while the element is
  /// active (its settings come from an inherited provider).
  FreehandAssistSession get _freehandAssist => _freehandAssistSession ??= FreehandAssistSession(
    settings: _assistSettings,
    onHold: _onQuickShapeHold,
  );

  /// Collapses high-frequency input samples into one canvas rebuild per frame.
  void _scheduleViewportRepaint(AppProvider appProvider) {
    if (_viewportRepaintScheduled) {
      return;
    }

    _viewportRepaintScheduled = true;
    SchedulerBinding.instance.scheduleFrameCallback((Duration _) {
      _viewportRepaintScheduled = false;
      if (mounted) {
        appProvider.repaintViewport();
      }
    });
  }
}
