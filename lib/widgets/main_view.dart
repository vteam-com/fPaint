import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:fpaint/constants/constants.dart';
import 'package:fpaint/helpers/viewport_transform_helper.dart';
import 'package:fpaint/l10n/app_localizations.dart';
import 'package:fpaint/l10n/app_localizations_x.dart';
import 'package:fpaint/models/fill_model.dart';
import 'package:fpaint/models/render_helper.dart';
import 'package:fpaint/models/selection_effect.dart';
import 'package:fpaint/models/stroke_symmetry.dart';
import 'package:fpaint/models/tool_kind.dart';
import 'package:fpaint/models/transform_model.dart';
import 'package:fpaint/providers/app_provider.dart';
import 'package:fpaint/providers/shell_provider.dart';
import 'package:fpaint/widgets/brush_size_edge_slider_overlay.dart';
import 'package:fpaint/widgets/canvas_gesture_handler.dart';
import 'package:fpaint/widgets/canvas_panel.dart';
import 'package:fpaint/widgets/effect_preview_bottom_sheet.dart';
import 'package:fpaint/widgets/fill_preview_overlay.dart';
import 'package:fpaint/widgets/fill_widget.dart';
import 'package:fpaint/widgets/layer_picker_puck.dart';
import 'package:fpaint/widgets/locked_layer_guard.dart';
import 'package:fpaint/widgets/looping_animation_controller.dart';
import 'package:fpaint/widgets/looping_paint.dart';
import 'package:fpaint/widgets/magnifying_eye_dropper.dart';
import 'package:fpaint/widgets/material_free.dart';
import 'package:fpaint/widgets/overlay_control_widgets.dart';
import 'package:fpaint/widgets/quick_menu.dart';
import 'package:fpaint/widgets/ruler_guide_overlay.dart';
import 'package:fpaint/widgets/selector_widget.dart';
import 'package:fpaint/widgets/symmetry_guide_overlay.dart';
import 'package:fpaint/widgets/text_editor.dart';
import 'package:fpaint/widgets/transform_widget.dart';
import 'package:fpaint/widgets/welcome_overlay.dart';

/// The main view of the application, which is a stateful widget.
/// This widget is responsible for managing the state of the main view,
/// including handling pointer events and scaling/centering the canvas.
class MainView extends StatefulWidget {
  /// Creates a [MainView].
  const MainView({
    super.key,
    this.isFullBleed = false,
    this.coveredWidth = 0,
  });

  /// How much of the canvas a panel floating over its left side covers; the
  /// image is fitted beside it.
  final double coveredWidth;

  /// Whether the canvas runs under a floating toolbar and the screen's insets,
  /// which its controls then keep clear of.
  final bool isFullBleed;

  @override
  State<MainView> createState() => _MainViewState();
}

/// State for [MainView], composing the canvas and editing overlays.
class _MainViewState extends State<MainView> {
  @override
  Widget build(BuildContext context) {
    final AppProvider appProvider = AppProvider.of(context);

    final ShellProvider shellProvider = ShellProvider.of(context);

    return RepaintBoundary(
      key: Keys.mainViewScreenshotBoundary,
      child: ListenableBuilder(
        listenable: shellProvider.canvasFitRequestListenable,
        builder: (BuildContext _, Widget? _) => LayoutBuilder(
          builder: (BuildContext context, BoxConstraints constraints) {
            // Keep the canvas viewport and every screen-space overlay in the same
            // layout pass so side-panel resizes cannot leave overlays one frame behind.
            if (shellProvider.canvasPlacement == CanvasAutoPlacement.fit) {
              appProvider.canvasFitToContainer(
                containerWidth: constraints.maxWidth - widget.coveredWidth,
                containerHeight: constraints.maxHeight,
                containerLeft: widget.coveredWidth,
              );
            }

            final Rect? controlsArea = _fullBleedControlsArea(context, constraints.biggest);

            return ListenableBuilder(
              listenable: appProvider.mainViewCompositeListenable,
              builder: (BuildContext _, Widget? _) {
                final bool hasActiveTransformOverlay = appProvider.hasActiveTransformOverlay;

                return Stack(
                  children: <Widget>[
                    CanvasGestureHandler(
                      child: _displayCanvas(appProvider),
                    ),

                    Positioned.fill(
                      child: WelcomeOverlay(
                        canvasSize: appProvider.layers.size,
                        viewport: appProvider.viewportTransform,
                      ),
                    ),

                    // Pointer-frequency gesture HUDs (smudge marquee, brush-size
                    // ring, wand tolerance readout) rebuild on their own narrow
                    // listenable so a 60 Hz preview update never re-evaluates the
                    // rest of this overlay stack.
                    Positioned.fill(
                      child: IgnorePointer(
                        child: RepaintBoundary(
                          child: ListenableBuilder(
                            listenable: appProvider.hudOverlayRepaintListenable,
                            builder: (BuildContext _, Widget? _) => _buildGestureHudOverlays(appProvider),
                          ),
                        ),
                      ),
                    ),

                    if (!hasActiveTransformOverlay &&
                        appProvider.effectPreviewModel.isVisible &&
                        appProvider.effectPreviewModel.previewImage != null &&
                        appProvider.effectPreviewModel.bounds != null)
                      // Placed by the full viewport transform, so the preview
                      // keeps sitting on its pixels when the view is rotated.
                      Positioned(
                        left: appProvider.canvasOffset.dx,
                        top: appProvider.canvasOffset.dy,
                        child: Transform(
                          transform: Matrix4.identity()
                            ..rotateZ(appProvider.canvasRotation)
                            ..scaleByDouble(
                              appProvider.layers.scale,
                              appProvider.layers.scale,
                              1,
                              1,
                            ),
                          alignment: Alignment.topLeft,
                          child: Transform.translate(
                            offset: appProvider.effectPreviewModel.bounds!.topLeft,
                            child: SizedBox(
                              width: appProvider.effectPreviewModel.bounds!.width,
                              height: appProvider.effectPreviewModel.bounds!.height,
                              child: RawImage(
                                image: appProvider.effectPreviewModel.previewImage,
                                fit: BoxFit.fill,
                                filterQuality: FilterQuality.high,
                              ),
                            ),
                          ),
                        ),
                      ),

                    //
                    // Color selection from image
                    //
                    if (!hasActiveTransformOverlay && appProvider.eyeDropPositionForBrush != null)
                      _buildEyeDropper(
                        appProvider: appProvider,
                        position: appProvider.eyeDropPositionForBrush!,
                      ),

                    if (!hasActiveTransformOverlay && appProvider.eyeDropPositionForFill != null)
                      _buildEyeDropper(
                        appProvider: appProvider,
                        position: appProvider.eyeDropPositionForFill!,
                      ),

                    //
                    // Layer selection from image
                    //
                    if (!hasActiveTransformOverlay && appProvider.layerPickerPosition != null)
                      LayerPickerPuck(
                        layers: appProvider.layers,
                        pointerPosition: appProvider.layerPickerPosition!,
                        pixelPosition: appProvider.toCanvas(appProvider.layerPickerPosition!),
                      ),

                    //
                    // Selection Widget
                    //
                    if (appProvider.selectorModel.isVisible && !hasActiveTransformOverlay)
                      SelectionRectWidget(
                        path1: appProvider.getPathAdjustToCanvasSizeAndPosition(
                          appProvider.selectorModel.path1,
                        ),
                        path2: appProvider.getPathAdjustToCanvasSizeAndPosition(
                          appProvider.selectorModel.path2,
                        ),
                        enableMoveAndResize:
                            appProvider.selectedTool == ToolKind.selector &&
                            !appProvider.transformModel.isVisible &&
                            !appProvider.selectorModel.isDrawing,
                        isDrawing: appProvider.selectorModel.isDrawing,
                        controlsArea: controlsArea,
                        onDrag: (Offset offset) {
                          appProvider.selectionTranslateByScreenDelta(offset);
                        },
                        onDuplicateMove: (Offset offset, bool duplicateOnNewLayer) async {
                          if (!duplicateOnNewLayer && !guardSelectedLayerUnlocked(context, appProvider)) {
                            return;
                          }

                          await appProvider.regionDuplicateMove(
                            appProvider.deltaToCanvas(offset),
                            onNewLayer: duplicateOnNewLayer,
                          );
                        },
                        onScale: (double factor) {
                          appProvider.selectionScaleUniform(factor);
                        },
                        onResize: (NineGridHandle handle, Offset offset) {
                          appProvider.selectionResize(handle, offset);
                        },
                        onRotate: (double angleRadians) {
                          appProvider.selectionRotate(angleRadians);
                        },
                        onToggleTransformMode: () async {
                          if (appProvider.transformModel.isVisible) {
                            appProvider.cancelTransform();
                            return;
                          }

                          if (!guardSelectedLayerUnlocked(context, appProvider)) {
                            return;
                          }

                          await appProvider.startTransform();
                        },
                        onCopy: () => appProvider.regionCopy(),
                        onDuplicate: () => appProvider.regionDuplicate(),
                        onCancel: () {
                          appProvider.clearSelectionAndRestorePreviousTool();
                        },
                        onEffectSelected: (SelectionEffect effect, BuildContext _) => applySelectionEffectChoice(
                          context,
                          appProvider: appProvider,
                          l10n: context.l10n,
                          effect: effect,
                        ),
                      ),

                    //
                    // Live fill preview (solid or gradient region) — a
                    // lightweight overlay, not baked into the layer.
                    //
                    if (!hasActiveTransformOverlay && appProvider.fillPreviewAction != null)
                      FillPreviewOverlay(
                        action: appProvider.fillPreviewAction!,
                        viewport: appProvider.viewportTransform,
                      ),

                    //
                    // Fill Widget (gradient handles + Apply/Cancel), on top of
                    // the preview overlay.
                    //
                    if (!hasActiveTransformOverlay && appProvider.fillModel.isVisible)
                      SizedBox(
                        width: double.infinity,
                        height: double.infinity,
                        child: FillWidget(
                          fillModel: appProvider.fillModel,
                          onUpdate: (GradientPoint _) {
                            appProvider.updateGradientPreview();
                          },
                          onApply: appProvider.applyGradientPreview,
                          onCancel: appProvider.cancelGradientPreview,
                        ),
                      ),

                    // Tolerance drag HUDs (fixed anchor marker + "Fill Tolerance"
                    // bar) — same narrow HUD listenable as the gesture HUDs.
                    Positioned.fill(
                      child: IgnorePointer(
                        child: RepaintBoundary(
                          child: ListenableBuilder(
                            listenable: appProvider.hudOverlayRepaintListenable,
                            builder: (BuildContext _, Widget? _) => _buildToleranceHudOverlays(
                              appProvider,
                              top: controlsArea?.top ?? AppSpacing.large,
                            ),
                          ),
                        ),
                      ),
                    ),

                    // On-canvas brush size slider (Procreate-style edge
                    // control): the touch-first counterpart of `[` / `]` and
                    // the Ctrl+Alt drag, shown while the side panel's own
                    // size slider is off screen.
                    // A phone held upright has it in the row along the bottom
                    // instead (see CompactLayout), off the artwork.
                    if (!hasActiveTransformOverlay &&
                        appProvider.canAdjustBrushSize &&
                        !(shellProvider.windowSizeClass == WindowSizeClass.compact &&
                            WindowSizeClass.isNarrow(constraints.maxWidth)))
                      BrushSizeEdgeSliderOverlay(
                        appProvider: appProvider,
                        shellProvider: shellProvider,
                      ),

                    if (!hasActiveTransformOverlay && appProvider.selectedTextObject != null) const TextEditor(),

                    // Ruler (straightedge + grips). It shows and hides itself
                    // from the ruler model; only the ruler takes input, so a
                    // stroke started beside it reaches the canvas, which locks
                    // it onto the ruler's edge. Below the symmetry guide, so
                    // that guide's small handles stay reachable over it.
                    if (!hasActiveTransformOverlay)
                      Positioned.fill(
                        child: RulerGuideOverlay(
                          model: appProvider.rulerModel,
                          viewport: appProvider.viewportTransform,
                          isToolActive: appProvider.toolHonorsRuler,
                        ),
                      ),

                    // Symmetry guide (axes + move/rotate handles). It shows and
                    // hides itself from the symmetry model; only its handles
                    // take input, so painting beside it reaches the canvas.
                    if (!hasActiveTransformOverlay)
                      Positioned.fill(
                        child: SymmetryGuideOverlay(
                          model: appProvider.symmetryModel,
                          viewport: appProvider.viewportTransform,
                          canvasSize: appProvider.layers.size,
                          isToolActive: appProvider.toolHonorsSymmetry,
                        ),
                      ),

                    //
                    // Transform overlay (perspective/skew)
                    //
                    if (appProvider.transformModel.isVisible)
                      TransformWidget(
                        model: appProvider.transformModel,
                        viewport: appProvider.viewportTransform,
                        controlsArea: controlsArea,
                        onChanged: () => appProvider.repaintMainView(),
                        onConfirm: () async {
                          final TransformSessionSource source = appProvider.transformModel.source;
                          final AppLocalizations l10n = AppLocalizations.of(this.context)!;
                          await appProvider.confirmTransform();
                          if (!mounted || source != TransformSessionSource.duplicateSelection) {
                            return;
                          }
                          final String targetLayerName = appProvider.layers.selectedLayer.name;
                          final String duplicateMessage = l10n.duplicatedOnLayer(targetLayerName);
                          showSnackBarIfMounted(this.context, duplicateMessage);
                        },
                        onCancel: () => appProvider.cancelTransform(),
                      ),

                    // On-canvas quick menu (recent tools, colors, size puck),
                    // topmost so it sits over every other overlay while open.
                    if (!hasActiveTransformOverlay)
                      Positioned.fill(
                        child: QuickMenu(
                          appProvider: appProvider,
                          interactionProfile: shellProvider.interactionLayoutProfile,
                        ),
                      ),
                  ],
                );
              },
            );
          },
        ),
      ),
    );
  }

  /// Builds a [MagnifyingEyeDropper] for either brush or fill color picking.
  Widget _buildEyeDropper({
    required AppProvider appProvider,
    required Offset position,
  }) {
    return MagnifyingEyeDropper(
      layers: appProvider.layers,
      pointerPosition: position,
      pixelPosition: appProvider.toCanvas(position),
    );
  }

  /// Builds the pointer-frequency gesture HUD overlays: the smudge/blur
  /// marquee (or its processing shimmer), the brush-size preview ring, and the
  /// live Edge Detection tolerance readout. Rebuilt on
  /// [AppProvider.hudOverlayRepaintListenable] only.
  Widget _buildGestureHudOverlays(AppProvider appProvider) {
    // The brush-size ring is a paint-tool affordance. The selector (incl. Edge
    // Detection wand) never paints, so it is hidden there — except when an
    // effect brush is armed, which paints (clipped to the selection) even
    // while the selector tool is active.
    final bool showBrushSizePreview =
        appProvider.isBrushSizePreviewVisible &&
        (appProvider.selectedTool != ToolKind.selector || appProvider.effectBrushModel.isArmed);

    return Stack(
      children: <Widget>[
        // Live smudge/blur gesture marquee (swept brush-width band). The
        // effect renders once on pointer-up; this is the only feedback during
        // the drag.
        if (appProvider.isPixelBrushGestureVisible)
          Positioned.fill(
            // During the drag: the static marquee. On pointer-up, while the
            // commit generates the image: a processing shimmer over the same
            // region.
            child: appProvider.isPixelBrushCommitting
                ? _PixelBrushProcessingShimmer(
                    points: appProvider.pixelBrushGesturePoints!,
                    brushSize: appProvider.pixelBrushGestureSize,
                    viewport: appProvider.viewportTransform,
                    symmetry: appProvider.pixelBrushGestureSymmetry,
                  )
                : CustomPaint(
                    painter: _PixelBrushGestureMarqueePainter(
                      points: appProvider.pixelBrushGesturePoints!,
                      brushSize: appProvider.pixelBrushGestureSize,
                      viewport: appProvider.viewportTransform,
                      symmetry: appProvider.pixelBrushGestureSymmetry,
                    ),
                  ),
          ),

        if (showBrushSizePreview && appProvider.brushSizePreviewPosition == null)
          Center(
            child: _BrushSizePreviewOverlay(
              diameter: appProvider.brushSizePreviewSize! * appProvider.layers.scale,
              color: appProvider.brushSizePreviewColor,
            ),
          ),

        if (showBrushSizePreview && appProvider.brushSizePreviewPosition != null)
          centeredPositioned(
            center: appProvider.brushSizePreviewPosition!,
            size: Size.square(appProvider.brushSizePreviewSize! * appProvider.layers.scale),
            child: _BrushSizePreviewOverlay(
              diameter: appProvider.brushSizePreviewSize! * appProvider.layers.scale,
              color: appProvider.brushSizePreviewColor,
            ),
          ),

        // Live Edge Detection tolerance readout, tagged near the finger while
        // dragging to grow/shrink the wand selection.
        if (appProvider.isWandToleranceHudVisible && appProvider.wandToleranceHudPosition != null)
          Positioned(
            left: appProvider.wandToleranceHudPosition!.dx + AppSpacing.large,
            top: appProvider.wandToleranceHudPosition!.dy - AppSpacing.largest * AppMath.pair,
            child: buildOverlayFeedbackBubble(
              label: '${appProvider.wandToleranceHudTolerance}%',
            ),
          ),
      ],
    );
  }

  /// Builds the tolerance-drag HUD overlays: the fixed marker pinned at the
  /// start of a tolerance drag (wand or paint bucket — the cursor is hidden,
  /// so this shows the maintained gesture start point) and the Procreate-style
  /// "Fill Tolerance NN%" bar. Rebuilt on
  /// [AppProvider.hudOverlayRepaintListenable] only. The labels sit [top] pixels
  /// down, clear of a toolbar floating over the canvas.
  Widget _buildToleranceHudOverlays(AppProvider appProvider, {required double top}) {
    return Stack(
      children: <Widget>[
        if (appProvider.tolerancePointerAnchor != null)
          centeredPositioned(
            center: appProvider.tolerancePointerAnchor!,
            size: const Size.square(AppInteraction.toleranceAnchorMarkerSize),
            child: const _ToleranceAnchorMarker(),
          ),

        if (appProvider.fillTolerancePreview != null)
          Positioned(
            top: top,
            left: AppMath.zero.toDouble(),
            right: AppMath.zero.toDouble(),
            child: Center(
              child: buildOverlayFeedbackBubble(
                label: '${context.l10n.colorTolerance}   ${appProvider.fillTolerancePreview}%',
              ),
            ),
          ),

        // Live viewport angle during a rotate gesture. Without it a snap to a
        // cardinal angle is invisible, so the user cannot tell a held 90° from
        // a nearly-90° drift.
        if (appProvider.isViewportRotationFeedbackVisible)
          Positioned(
            top: top,
            left: AppMath.zero.toDouble(),
            right: AppMath.zero.toDouble(),
            child: Center(
              child: buildOverlayFeedbackBubble(
                label: context.l10n.degreesValue(radiansToDegrees(appProvider.canvasRotation).round()),
              ),
            ),
          ),
      ],
    );
  }

  /// Builds the canvas display widget.
  ///
  /// This method is responsible for creating the widget that displays the
  /// canvas, applying the necessary transformations for panning and scaling.
  Widget _displayCanvas(AppProvider appProvider) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        gradient: RadialGradient(
          center: Alignment.topCenter,
          colors: <Color>[
            AppColors.grey50,
            AppColors.grey,
          ],
          stops: <double>[0, 1],
        ),
      ),
      child: SizedBox.expand(
        child: LayoutBuilder(
          builder: (BuildContext _, BoxConstraints constraints) {
            final ViewportTransform viewport = appProvider.viewportTransform;
            // Under rotation the visible canvas region is a rotated quad, so
            // culling uses the bounding box of the inverse-mapped viewport
            // corners; scaling the viewport rect alone would clip visible
            // content away mid-rotation.
            final Rect visibleCanvasBounds = viewport
                .visibleCanvasBounds(Rect.fromLTWH(0, 0, constraints.maxWidth, constraints.maxHeight))
                .intersect(Offset.zero & appProvider.layers.size);
            return CanvasPanel(
              viewport: viewport,
              visibleCanvasBounds: visibleCanvasBounds,
            );
          },
        ),
      ),
    );
  }

  /// The part of a [viewport]-sized canvas where a full-bleed layout keeps the
  /// editing controls, clear of the edges, the notch and what floats over the
  /// canvas; null when the canvas has its own room, where they follow what they edit.
  Rect? _fullBleedControlsArea(BuildContext context, Size viewport) {
    if (!widget.isFullBleed) {
      return null;
    }
    const EdgeInsets controlInsets = EdgeInsets.fromLTRB(
      AppSpacing.medium,
      AppLayout.shellTopBarHeight + AppSpacing.medium,
      AppSpacing.medium,
      AppSpacing.medium,
    );
    return (MediaQuery.paddingOf(context) + controlInsets).deflateRect(Offset.zero & viewport);
  }
}

/// A fixed ring-and-dot marker pinned at the start of a horizontal tolerance
/// drag, shown while the OS cursor is hidden so the gesture reads as adjusting a
/// value in place.
class _ToleranceAnchorMarker extends StatelessWidget {
  const _ToleranceAnchorMarker();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: AppInteraction.toleranceAnchorMarkerSize,
      height: AppInteraction.toleranceAnchorMarkerSize,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: AppColors.white, width: AppStroke.regular),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: AppColors.black.withValues(alpha: AppVisual.half),
            blurRadius: AppSpacing.thin,
          ),
        ],
      ),
      child: Center(
        child: Container(
          width: AppSpacing.small,
          height: AppSpacing.small,
          decoration: const BoxDecoration(
            shape: BoxShape.circle,
            color: AppColors.black,
          ),
        ),
      ),
    );
  }
}

class _BrushSizePreviewOverlay extends StatelessWidget {
  const _BrushSizePreviewOverlay({
    required this.diameter,
    required this.color,
  });
  final Color color;
  final double diameter;
  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      key: Keys.brushSizePreviewOverlay,
      painter: _BrushSizePreviewOverlayPainter(color: color),
      child: SizedBox(
        width: diameter,
        height: diameter,
      ),
    );
  }
}

class _BrushSizePreviewOverlayPainter extends CustomPainter {
  const _BrushSizePreviewOverlayPainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final Offset center = size.center(Offset.zero);
    final double radius = math.max(
      AppMath.zero.toDouble(),
      (math.min(size.width, size.height) - AppLayout.brushSizePreviewBorderWidth) / AppMath.pair,
    );

    final Paint fillPaint = Paint()
      ..color = color.withAlpha(AppMath.zero)
      ..style = PaintingStyle.fill;
    canvas.drawCircle(center, radius, fillPaint);

    // Alternating black/white dashes sized to divide the ring evenly, so the
    // pattern closes seamlessly and reads on any background.
    final double circumference = AppMath.radiansPerFullTurn * radius;
    final int segmentCount = math.max(
      AppMath.eight,
      (circumference / AppLayout.brushSizePreviewDashLength).round(),
    );
    drawTwoToneDashedPath(
      canvas,
      Path()..addOval(Rect.fromCircle(center: center, radius: radius)),
      dashLength: circumference / segmentCount,
      firstPaint: _ringPaint(AppColors.black),
      secondPaint: _ringPaint(AppColors.white),
    );
  }

  Paint _ringPaint(Color color) {
    return Paint()
      ..color = color
      ..strokeWidth = AppLayout.brushSizePreviewBorderWidth
      ..style = PaintingStyle.stroke;
  }

  @override
  bool shouldRepaint(covariant _BrushSizePreviewOverlayPainter oldDelegate) {
    return oldDelegate.color != color;
  }
}

/// Minimum on-screen width of the swept smudge/blur band (px).
const double _kPixelBrushBandMinWidth = 1.5;

/// On-screen width of the band a brush of [brushSize] sweeps through [viewport].
double _pixelBrushBandWidth(double brushSize, ViewportTransform viewport) {
  return math.max(_kPixelBrushBandMinWidth, brushSize * viewport.scale);
}

/// A round-ended stroke [width] pixels wide; the caller sets its colour or
/// shader.
Paint _pixelBrushBandPaint(double width) {
  return Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = width
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round;
}

/// Builds the on-screen centre-line path for a smudge/blur gesture: gesture
/// [points] (canvas space) mapped through [viewport] — the same transform the
/// canvas panel uses — with one sub-path per [symmetry] copy. A single point
/// yields a zero-length segment so a round cap renders the footprint.
Path _pixelBrushStrokePath(List<Offset> points, ViewportTransform viewport, StrokeSymmetry? symmetry) {
  final Path path = Path();
  for (final List<Offset> stroke in symmetry?.pointsForEachCopy(points) ?? <List<Offset>>[points]) {
    final Offset first = viewport.toScreen(stroke.first);
    path.moveTo(first.dx, first.dy);
    if (stroke.length == AppMath.one) {
      path.lineTo(first.dx, first.dy);
      continue;
    }
    for (final Offset point in stroke.skip(AppMath.one)) {
      final Offset local = viewport.toScreen(point);
      path.lineTo(local.dx, local.dy);
    }
  }
  return path;
}

/// Draws the in-progress smudge/blur gesture as a swept brush-width band with a
/// thin outline, in main-view space. Points are in canvas coordinates and are
/// mapped to screen through [ViewportTransform] — the same transform the canvas
/// panel uses — so the band tracks the pixels that will be affected.
class _PixelBrushGestureMarqueePainter extends CustomPainter {
  const _PixelBrushGestureMarqueePainter({
    required this.points,
    required this.brushSize,
    required this.viewport,
    required this.symmetry,
  });

  final List<Offset> points;
  final double brushSize;
  final ViewportTransform viewport;
  final StrokeSymmetry? symmetry;

  /// Alpha of the soft dark band edge (0–255) — for definition on any content,
  /// deliberately lighter than a hard outline.
  static const int _edgeAlpha = 70;

  /// Alpha of the translucent light band fill (0–255).
  static const int _fillAlpha = 70;

  /// On-screen width of the thin dashed marquee centre line (px).
  static const double _marqueeLineWidth = 2.0;

  /// Length of each marquee dash and of the gap between successive dashes (px).
  /// The light dashes are phase-shifted by one dash length to fill the gaps, so
  /// the two interleave into a continuous dark/light "marching ants" line.
  static const double _dashLength = 6.0;

  /// Alpha of the dark marquee dashes (0–255).
  static const int _dashDarkAlpha = 160;

  /// Alpha of the light marquee dashes interleaved with the dark ones (0–255).
  static const int _dashLightAlpha = 190;

  @override
  void paint(Canvas canvas, Size size) {
    if (points.isEmpty) {
      return;
    }

    final Path path = _pixelBrushStrokePath(points, viewport, symmetry);
    final double bandWidth = _pixelBrushBandWidth(brushSize, viewport);

    // A soft translucent band showing the affected brush-width area, with a
    // faint edge for definition on any content. A single swept stroke per paint
    // (no per-frame outline math), so cost matches the plain band.
    canvas.drawPath(path, _pixelBrushBandPaint(bandWidth)..color = AppColors.black.withAlpha(_edgeAlpha));

    final double fillWidth = math.max(
      AppMath.zero.toDouble(),
      bandWidth - (AppMath.pair * _kPixelBrushBandMinWidth),
    );
    canvas.drawPath(path, _pixelBrushBandPaint(fillWidth)..color = AppColors.white.withAlpha(_fillAlpha));

    // A thin dark/light dashed marquee tracing the stroke centre — the "marching
    // ants" cue. Kept thin (not swept at brush width) so dashes never fan out on
    // a dense freehand path; dashing the centre line is cheap (one PathMetrics
    // walk, no per-frame outline computation).
    _drawDashedCentreLine(canvas, path);
  }

  /// Draws [path] as a thin dark/light dashed line: dark dashes occupy the first
  /// half of each `2·_dashLength` period, light dashes the second, so together
  /// they read as a continuous marching-ants marquee. A zero-length path (a
  /// tap) yields no dashes, leaving just the footprint band.
  void _drawDashedCentreLine(Canvas canvas, Path path) {
    drawTwoToneDashedPath(
      canvas,
      path,
      dashLength: _dashLength,
      firstPaint: _dashPaint(AppColors.black.withAlpha(_dashDarkAlpha)),
      secondPaint: _dashPaint(AppColors.white.withAlpha(_dashLightAlpha)),
    );
  }

  Paint _dashPaint(Color color) => Paint()
    ..color = color
    ..style = PaintingStyle.stroke
    ..strokeWidth = _marqueeLineWidth
    ..strokeCap = StrokeCap.butt
    ..strokeJoin = StrokeJoin.round;

  @override
  bool shouldRepaint(covariant _PixelBrushGestureMarqueePainter oldDelegate) {
    return !identical(oldDelegate.points, points) ||
        !identical(oldDelegate.symmetry, symmetry) ||
        oldDelegate.brushSize != brushSize ||
        oldDelegate.viewport != viewport;
  }
}

/// Processing overlay shown over the affected region while a smudge/blur commit
/// generates the image: a light "shimmer" sweeps across the swept band (à la
/// iOS Photos Clean Up). [LoopingPaint] isolates it in a [RepaintBoundary] so
/// its per-frame repaint re-runs only this tiny painter and never
/// re-rasterizes the canvas.
class _PixelBrushProcessingShimmer extends StatelessWidget {
  const _PixelBrushProcessingShimmer({
    required this.points,
    required this.brushSize,
    required this.viewport,
    required this.symmetry,
  });
  static const Duration _sweepPeriod = Duration(milliseconds: 1100);
  final double brushSize;
  final List<Offset> points;
  final StrokeSymmetry? symmetry;
  final ViewportTransform viewport;
  @override
  Widget build(BuildContext context) {
    return LoopingPaint(
      duration: _sweepPeriod,
      size: Size.infinite,
      painterBuilder: (Animation<double> loop) => _PixelBrushProcessingShimmerPainter(
        loop,
        points: points,
        brushSize: brushSize,
        viewport: viewport,
        symmetry: symmetry,
      ),
    );
  }
}

/// Paints the smudge/blur processing shimmer: a faint base band over the
/// affected area plus a bright light stripe swept across it by [progress]
/// (0→1, looping). The stripe is masked to the band by using it as the stroke
/// shader, so the shimmer only lights up the pixels being generated.
class _PixelBrushProcessingShimmerPainter extends LoopingPainter {
  _PixelBrushProcessingShimmerPainter(
    super.animation, {
    required this.points,
    required this.brushSize,
    required this.viewport,
    required this.symmetry,
  });

  final List<Offset> points;
  final double brushSize;
  final ViewportTransform viewport;
  final StrokeSymmetry? symmetry;

  /// Alpha of the faint base band so the region stays visible between sweeps.
  static const int _baseAlpha = 45;

  /// Alpha of the bright shimmer stripe at its centre.
  static const int _shimmerAlpha = 140;

  /// Width of the sweeping stripe as a fraction of the band's bounding width.
  static const double _stripeFraction = 0.35;

  @override
  void paint(Canvas canvas, Size size) {
    if (points.isEmpty) {
      return;
    }

    final Path path = _pixelBrushStrokePath(points, viewport, symmetry);
    final double bandWidth = _pixelBrushBandWidth(brushSize, viewport);

    // Faint base band so the affected region reads as "busy" between sweeps.
    canvas.drawPath(path, _pixelBrushBandPaint(bandWidth)..color = AppColors.white.withAlpha(_baseAlpha));

    // Bright stripe swept across the band's bounds, masked to the band by using
    // the gradient as the stroke's shader.
    final Rect bounds = path.getBounds().inflate(bandWidth / AppMath.pair);
    if (bounds.width <= AppMath.zero || bounds.height <= AppMath.zero) {
      return;
    }
    final double stripeWidth = math.max(bandWidth, bounds.width * _stripeFraction);
    final double startX = bounds.left - stripeWidth;
    final double stripeX = startX + ((bounds.right - startX) * progress);
    final Rect stripeRect = Rect.fromLTWH(stripeX, bounds.top, stripeWidth, bounds.height);
    final Shader shimmer = LinearGradient(
      begin: Alignment.centerLeft,
      end: Alignment.centerRight,
      colors: <Color>[
        AppColors.white.withAlpha(AppMath.zero),
        AppColors.white.withAlpha(_shimmerAlpha),
        AppColors.white.withAlpha(AppMath.zero),
      ],
    ).createShader(stripeRect);
    canvas.drawPath(path, _pixelBrushBandPaint(bandWidth)..shader = shimmer);
  }

  @override
  bool shouldRepaint(covariant _PixelBrushProcessingShimmerPainter oldDelegate) {
    return !identical(oldDelegate.animation, animation) ||
        !identical(oldDelegate.points, points) ||
        !identical(oldDelegate.symmetry, symmetry) ||
        oldDelegate.brushSize != brushSize ||
        oldDelegate.viewport != viewport;
  }
}
