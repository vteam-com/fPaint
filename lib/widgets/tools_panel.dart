import 'package:flutter/widgets.dart';
import 'package:fpaint/constants/constants.dart';
import 'package:fpaint/helpers/color_helper.dart';
import 'package:fpaint/l10n/app_localizations.dart';
import 'package:fpaint/l10n/app_localizations_x.dart';
import 'package:fpaint/models/app_icon_enum.dart';
import 'package:fpaint/models/fill_model.dart';
import 'package:fpaint/models/fill_region_options.dart';
import 'package:fpaint/models/hatch_marks.dart';
import 'package:fpaint/models/hatch_pattern.dart';
import 'package:fpaint/models/tool_kind.dart';
import 'package:fpaint/models/user_action_drawing.dart';
import 'package:fpaint/providers/app_provider.dart';
import 'package:fpaint/widgets/app_icon.dart';
import 'package:fpaint/widgets/app_reveal_switcher.dart';
import 'package:fpaint/widgets/brush_intensity_picker.dart';
import 'package:fpaint/widgets/brush_size_picker.dart';
import 'package:fpaint/widgets/brush_style_picker.dart';
import 'package:fpaint/widgets/collapsible_tool_option.dart';
import 'package:fpaint/widgets/color_picker_dialog.dart';
import 'package:fpaint/widgets/color_preview.dart';
import 'package:fpaint/widgets/color_selector.dart';
import 'package:fpaint/widgets/gradient_color_list_editor.dart';
import 'package:fpaint/widgets/halftone_size_picker.dart';
import 'package:fpaint/widgets/hatch_tool_option.dart';
import 'package:fpaint/widgets/material_free.dart';
import 'package:fpaint/widgets/palette_shelf.dart';
import 'package:fpaint/widgets/picker_slider_tool_option.dart';
import 'package:fpaint/widgets/pixels_tool_option.dart';
import 'package:fpaint/widgets/ruler_tool_option.dart';
import 'package:fpaint/widgets/stroke_stabilizer_tool_option.dart';
import 'package:fpaint/widgets/symmetry_tool_option.dart';
import 'package:fpaint/widgets/text_attributes_widget.dart';
import 'package:fpaint/widgets/tolerance_picker.dart';
import 'package:fpaint/widgets/tool_attribute_widget.dart';
import 'package:fpaint/widgets/tool_family_rail.dart';
import 'package:fpaint/widgets/top_colors.dart';

/// Represents a panel that displays tools for the application.
/// The ToolsPanel is a stateless widget that displays a set of tools
/// that the user can interact with to perform various actions in the
/// application. It includes a list of tools, as well as any associated
/// attributes or settings for the selected tool.
class ToolsPanel extends StatelessWidget {
  const ToolsPanel({
    super.key,
    required this.minimal,
  });

  /// A boolean indicating whether the panel is in minimal mode.
  final bool minimal;
  @override
  Widget build(BuildContext context) {
    final AppProvider appProvider = AppProvider.of(context);

    return SingleChildScrollView(
      scrollDirection: Axis.vertical,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          ToolFamilyRail(
            minimal: minimal,
            // An armed effect is a brush too: its strokes mirror and follow
            // the ruler like any other.
            effectParams: Wrap(
              runSpacing: minimal ? AppSpacing.small : AppSpacing.thin,
              alignment: WrapAlignment.center,
              children: <Widget>[_symmetryOption(appProvider), _rulerOption(appProvider)],
            ),
            gestureParams: ListenableBuilder(
              listenable: appProvider.toolOptionsRepaintListenable,
              builder: (BuildContext _, Widget? _) {
                final ToolKind selectedTool = appProvider.selectedTool;

                return AppRevealSwitcher(
                  child: KeyedSubtree(
                    key: ValueKey<ToolKind>(selectedTool),
                    child: Padding(
                      padding: const EdgeInsets.only(left: AppSpacing.medium),
                      child: Wrap(
                        runSpacing: minimal ? AppSpacing.small : AppSpacing.thin,
                        alignment: WrapAlignment.center,
                        children: getWidgetForSelectedTool(
                          context: context,
                          appProvider: appProvider,
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          // Top colors and the artist's palettes: pinned at the bottom, after the Elements
          // section, for every tool that supports it.
          ListenableBuilder(
            listenable: Listenable.merge(<Listenable>[
              appProvider.selectedActionRepaintListenable,
              appProvider.toolOptionsRepaintListenable,
            ]),
            builder: (BuildContext context, Widget? _) {
              final ToolKind selectedTool = appProvider.selectedTool;
              final bool showTopColors =
                  appProvider.effectBrushModel.effect == null &&
                  selectedTool != ToolKind.text &&
                  selectedTool.isSupported(ActionOptions.topColors);
              if (!showTopColors) {
                return const SizedBox.shrink();
              }

              final AppLocalizations l10n = context.l10n;
              return Padding(
                padding: const EdgeInsets.only(left: AppSpacing.medium),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: minimal ? AppSpacing.small : AppSpacing.thin,
                  children: <Widget>[
                    buildToolOptionTopColors(LayersProvider.of(context), appProvider, minimal, l10n),
                    CollapsibleToolOption(
                      compact: minimal,
                      toggleKey: Keys.toolPanelPalettesToggle,
                      name: l10n.palettes,
                      child: PaletteShelf(appProvider: appProvider, compact: minimal),
                    ),
                  ],
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  /// Adds a tool option for brush or fill color.
  void addToolOptionColor(
    List<Widget> widgets,
    AppProvider appProvider,
    BuildContext context,
    bool isBrush,
  ) {
    final AppLocalizations l10n = context.l10n;
    final String name = isBrush ? l10n.brushColor : l10n.fillColor;
    final Key previewKey = isBrush ? Keys.toolPanelBrushColor1 : Keys.toolPanelFillColor;
    final Color color = isBrush ? appProvider.brushColor : appProvider.fillColor;
    final bool isPickFromCanvasActive = isBrush
        ? appProvider.eyeDropPositionForBrush != null
        : appProvider.eyeDropPositionForFill != null;
    _addToolOptionColor(
      widgets: widgets,
      context: context,
      name: name,
      previewKey: previewKey,
      color: color,
      isPickFromCanvasActive: isPickFromCanvasActive,
      onColorChanged: (Color selectedColor) {
        if (isBrush) {
          appProvider.brushColor = selectedColor;
        } else {
          appProvider.fillColor = selectedColor;
        }
      },
      onPickFromCanvas: () {
        if (isBrush) {
          appProvider.eyeDropPositionForFill = null;
          appProvider.eyeDropPositionForBrush = appProvider.canvasCenter;
        } else {
          appProvider.eyeDropPositionForBrush = null;
          appProvider.eyeDropPositionForFill = appProvider.canvasCenter;
        }
        appProvider.update();
      },
    );
  }

  /// Adds a tool option for color tolerance.
  Widget addToolOptionTolerance(
    BuildContext context,
    AppProvider appProvider,
  ) {
    final AppLocalizations l10n = context.l10n;

    return PickerSliderToolOption(
      compact: minimal,
      name: l10n.colorTolerance,
      icon: AppIcon.support,
      onOpenPicker: () {
        showTolerancePicker(context, appProvider.tolerance, (int newValue) {
          appProvider.tolerance = newValue;
        });
      },
      inlineControl: TolerancePicker(
        title: l10n.tolerance,
        value: appProvider.tolerance,
        onChanged: (int value) {
          appProvider.tolerance = value;
        },
      ),
    );
  }

  /// Builds the tool option for top colors.
  Widget buildToolOptionTopColors(
    LayersProvider layers,
    AppProvider appProvider,
    bool minimal,
    AppLocalizations l10n,
  ) {
    return ListenableBuilder(
      listenable: Listenable.merge(<Listenable>[layers.topColorsListenable, layers.recentColors]),
      builder: (BuildContext _, Widget? _) {
        final List<ColorUsage> paletteColors = layers.recentColors.prioritizeTopColors(layers.topColors);
        return CollapsibleToolOption(
          compact: minimal,
          toggleKey: Keys.toolPanelTopColorsToggle,
          name: l10n.topColors(paletteColors.length),
          child: TopColors(
            colorUsages: paletteColors,
            onRefresh: layers.evaluateTopColor,
            onColorPicked: appProvider.applyPaletteColor,
            minimal: minimal,
            showHeader: false,
            autoRefreshOnIdle: true,
            refreshRevision: layers.topColorsRefreshRevision,
            sortColors: false,
          ),
        );
      },
    );
  }

  /// Returns a list of widgets representing the attributes for the selected tool.
  List<Widget> getWidgetForSelectedTool({
    required BuildContext context,
    required AppProvider appProvider,
  }) {
    final List<Widget> widgets = <Widget>[];
    final AppLocalizations l10n = context.l10n;
    final ToolKind selectedTool = appProvider.selectedTool;

    switch (selectedTool) {
      case ToolKind.fill:
        widgets.add(
          ToolAttributeWidget(
            compact: minimal,
            name: l10n.toolFill,
            childRight: Wrap(
              alignment: WrapAlignment.center,
              children: <Widget>[
                //
                // Fill Solid
                //
                _buildActionPicker(
                  key: Keys.toolFillModeSolid,
                  minimal: minimal,
                  name: l10n.toolSolid,
                  icon: AppIcon.fillSolid,
                  isSelected: appProvider.fillModel.mode == FillMode.solid,
                  onPressed: () {
                    appProvider.setFillMode(FillMode.solid);
                  },
                ),
                //
                // Linear Gradient
                //
                _buildActionPicker(
                  key: Keys.toolFillModeLinear,
                  minimal: minimal,
                  name: l10n.toolLinearGradient,
                  icon: AppIcon.fillLinear,
                  isSelected: appProvider.fillModel.mode == FillMode.linear,
                  onPressed: () {
                    appProvider.setFillMode(FillMode.linear);
                  },
                ),
                //
                // Radial Gradient
                //
                _buildActionPicker(
                  key: Keys.toolFillModeRadial,
                  minimal: minimal,
                  name: l10n.toolRadialGradient,
                  icon: AppIcon.fillRadial,
                  isSelected: appProvider.fillModel.mode == FillMode.radial,
                  onPressed: () {
                    appProvider.setFillMode(FillMode.radial);
                  },
                ),
              ],
            ),
          ),
        );
        // For solid mode show a single fill-color picker.
        // When halftone is enabled, that same color becomes the dot color.
        // For gradient modes show the multi-stop color list editor.
        if (appProvider.fillModel.mode == FillMode.solid) {
          addToolOptionColor(widgets, appProvider, context, false);
          _addHalftoneSlider(widgets, appProvider, context);
          _addFillHatchOption(widgets, appProvider, context);
        } else {
          _addGradientColorEditor(widgets, appProvider, context);
          _addHalftoneSlider(widgets, appProvider, context);
        }
        widgets.add(addToolOptionTolerance(context, appProvider));
        _addFillLineArtOptions(widgets, appProvider, context);
        break;

      case ToolKind.text:
        widgets.add(
          TextAttributesWidget(
            minimal: minimal,
          ),
        );
        break;
      case ToolKind.selector:
        // Selection tooling lives on the canvas (sub-toolbar + bottom sheets),
        // not in the side panel — see shell_selection_sub_toolbar.dart.
        break;

      default:
        final String title = selectedTool == ToolKind.pencil ? l10n.pencilSize : l10n.brushSize;
        final BrushSizeRange sizeRange = selectedTool.brushSizeRange();

        // Brush Size
        if (selectedTool.isSupported(ActionOptions.brushSize)) {
          widgets.add(
            PickerSliderToolOption(
              key: Keys.toolBrushSizeTool,
              compact: minimal,
              name: title,
              buttonKey: Keys.toolBrushSizeButton,
              icon: AppIcon.lineWeight,
              onOpenPicker: () {
                showBrushSizePicker(
                  context: context,
                  title: title,
                  titleIcon: const AppSvgIcon(icon: AppIcon.lineWeight),
                  value: appProvider.brushSize,
                  min: sizeRange.min,
                  max: sizeRange.max,
                  onChanged: (double newValue) {
                    appProvider.brushSize = newValue;
                  },
                );
              },
              inlineControl: BrushSizePicker(
                key: Keys.toolBrushSizeSlider,
                title: title,
                value: appProvider.brushSize,
                min: sizeRange.min,
                max: sizeRange.max,
                onChanged: (double value) {
                  appProvider.brushSize = value;
                },
              ),
            ),
          );
        }

        if (selectedTool.isSupported(ActionOptions.strokeStabilizer)) {
          widgets.add(
            StrokeStabilizerToolOption(
              key: Keys.toolStrokeStabilizerTool,
              preferences: appProvider.preferences,
              compact: minimal,
            ),
          );
        }

        if (selectedTool.isSupported(ActionOptions.symmetry)) {
          widgets.add(_symmetryOption(appProvider));
        }

        if (selectedTool.isSupported(ActionOptions.ruler)) {
          widgets.add(_rulerOption(appProvider));
        }

        if (selectedTool.isSupported(ActionOptions.brushIntensity)) {
          widgets.add(
            PickerSliderToolOption(
              key: Keys.toolBrushIntensityTool,
              compact: minimal,
              name: l10n.effectIntensity,
              buttonKey: Keys.toolBrushIntensityButton,
              icon: selectedTool.icon,
              onOpenPicker: () {
                showBrushIntensityPicker(
                  context: context,
                  title: l10n.effectIntensity,
                  titleIcon: AppSvgIcon(icon: selectedTool.icon),
                  value: appProvider.brushIntensity,
                  onChanged: (double newValue) {
                    appProvider.brushIntensity = newValue;
                  },
                );
              },
              inlineControl: buildBrushIntensitySlider(
                key: Keys.toolBrushIntensitySlider,
                l10n: l10n,
                value: appProvider.brushIntensity,
                onChanged: (double value) {
                  appProvider.brushIntensity = value;
                },
              ),
            ),
          );
        }

        // Brush Style
        if (selectedTool.isSupported(ActionOptions.brushStyle)) {
          widgets.add(
            PickerSliderToolOption(
              compact: minimal,
              name: l10n.brushStyle,
              icon: AppIcon.lineStyle,
              onOpenPicker: () => _openBrushLibrary(context, appProvider),
              inlineControl: BrushStyleSwatch(
                value: appProvider.brushStyle,
                onTap: () => _openBrushLibrary(context, appProvider),
              ),
            ),
          );

          // Hatch geometry, only while a hatch style is the brush style.
          if (appProvider.brushStyle.isHatch) {
            widgets.add(
              buildHatchToolOption(
                context: context,
                compact: minimal,
                pattern: appProvider.hatchPattern.copyWith(crossed: appProvider.brushStyle == BrushStyle.crossHatch),
                onChanged: (HatchPattern next) => _applyBrushHatch(appProvider, next),
                buttonKey: Keys.toolBrushHatchButton,
                sliderKey: Keys.toolBrushHatchSlider,
              ),
            );
          }

          // Tapered-mark geometry, only for the hatch marks style.
          if (appProvider.brushStyle == BrushStyle.hatchMarks) {
            widgets.add(
              buildHatchMarksToolOption(
                context: context,
                compact: minimal,
                marks: appProvider.hatchMarks,
                onChanged: (HatchMarks next) => appProvider.hatchMarks = next,
                buttonKey: Keys.toolBrushHatchMarksButton,
                sliderKey: Keys.toolBrushHatchMarksSlider,
              ),
            );
          }
        }

        final List<Widget> colors = <Widget>[];
        if (selectedTool.isSupported(ActionOptions.brushColor)) {
          addToolOptionColor(colors, appProvider, context, true);
        }
        if (selectedTool.isSupported(ActionOptions.colorFill)) {
          addToolOptionColor(colors, appProvider, context, false);
        }
        // The rail is tall and often cut short (a tablet or an unfolded phone
        // on its side), so there the colors come first, in view.
        widgets.insertAll(minimal ? AppMath.zero : widgets.length, colors);

        // Color Tolerance used by Fill and Magic wand
        if (selectedTool.isSupported(ActionOptions.tolerance)) {
          widgets.add(addToolOptionTolerance(context, appProvider));
        }
    }

    return widgets;
  }

  /// Adds the toggleable hatch pattern row for solid flood fills.
  void _addFillHatchOption(
    List<Widget> widgets,
    AppProvider appProvider,
    BuildContext context,
  ) {
    final FillModel fillModel = appProvider.fillModel;
    widgets.add(
      buildHatchToolOption(
        context: context,
        compact: minimal,
        pattern: appProvider.hatchPattern.copyWith(crossed: fillModel.hatchCrossed),
        onChanged: (HatchPattern next) {
          appProvider.hatchPattern = next;
          // Last, so the open gradient preview re-renders with both changes.
          appProvider.setFillHatchCrossed(next.crossed);
        },
        sliderKey: Keys.toolFillHatchSlider,
        enabled: fillModel.hatchEnabled,
        onEnabledChanged: (bool value) {
          appProvider.setFillHatchEnabled(value);
        },
        enabledToggleKey: Keys.toolFillHatchToggle,
      ),
    );
  }

  /// Adds how the fill treats the lines around it: the gaps it closes and how
  /// far it reaches under them.
  void _addFillLineArtOptions(
    List<Widget> widgets,
    AppProvider appProvider,
    BuildContext context,
  ) {
    final AppLocalizations l10n = context.l10n;
    final FillRegionOptions options = appProvider.fillRegionOptions;
    widgets.addAll(<Widget>[
      PixelsToolOption(
        compact: minimal,
        name: l10n.fillCloseGaps,
        icon: AppIcon.fillCloseGap,
        value: options.closeGap,
        max: AppFloodFill.closeGapMax,
        onChanged: (int value) =>
            appProvider.fillRegionOptions = appProvider.fillRegionOptions.copyWith(closeGap: value),
        buttonKey: Keys.toolFillCloseGapButton,
        sliderKey: Keys.toolFillCloseGapSlider,
      ),
      PixelsToolOption(
        compact: minimal,
        name: l10n.fillExpand,
        icon: AppIcon.fillExpand,
        value: options.expand,
        max: AppFloodFill.expandMax,
        onChanged: (int value) => appProvider.fillRegionOptions = appProvider.fillRegionOptions.copyWith(expand: value),
        buttonKey: Keys.toolFillExpandButton,
        sliderKey: Keys.toolFillExpandSlider,
      ),
    ]);
  }

  /// Adds the gradient color list editor for linear/radial fill modes.
  void _addGradientColorEditor(
    List<Widget> widgets,
    AppProvider appProvider,
    BuildContext context,
  ) {
    final AppLocalizations l10n = context.l10n;
    widgets.add(
      ToolAttributeWidget(
        compact: minimal,
        name: l10n.gradientColors,
        showsName: true,
        childLeft: minimal
            ? colorPreviewWithTransparentPaper(
                key: Keys.toolPanelFillColor,
                minimal: minimal,
                color: appProvider.fillModel.gradientStopColors.first,
                onPressed: () {
                  showColorPicker(
                    context: context,
                    title: l10n.gradientColors,
                    color: appProvider.fillModel.gradientStopColors.first,
                    onSelectedColor: (Color picked) {
                      appProvider.fillModel.setGradientStopColor(AppMath.zero, picked);
                      appProvider.updateGradientPreview();
                    },
                  );
                },
              )
            : null,
        childRight: minimal
            ? null
            : GradientColorListEditor(
                fillModel: appProvider.fillModel,
                onChanged: appProvider.updateGradientPreview,
              ),
      ),
    );
  }

  /// Adds the halftone size slider for flood fills.
  void _addHalftoneSlider(
    List<Widget> widgets,
    AppProvider appProvider,
    BuildContext context,
  ) {
    final AppLocalizations l10n = context.l10n;
    final bool halftoneEnabled = appProvider.fillModel.halftoneEnabled;
    final int halftonePercent = appProvider.fillModel.halftoneMaxDotSizePercent;

    void updateHalftonePercent(int value) => appProvider.setFillHalftoneMaxDotSizePercent(value);

    void updateHalftoneEnabled(bool value) => appProvider.setFillHalftoneEnabled(value);

    widgets.add(
      PickerSliderToolOption(
        compact: minimal,
        name: l10n.toolHalftone,
        enabled: halftoneEnabled,
        onEnabledChanged: updateHalftoneEnabled,
        enabledToggleKey: Keys.toolFillHalftoneToggle,
        icon: AppIcon.halftone,
        isSelected: halftoneEnabled,
        tooltip: l10n.toolHalftone,
        onOpenPicker: () {
          showHalftoneSizePicker(
            context: context,
            value: halftonePercent,
            enabled: halftoneEnabled,
            onChanged: updateHalftonePercent,
            onEnabledChanged: updateHalftoneEnabled,
          );
        },
        inlineControl: buildHalftoneSizeSlider(
          key: Keys.toolFillHalftoneSlider,
          l10n: l10n,
          value: halftonePercent,
          onChanged: halftoneEnabled ? updateHalftonePercent : null,
        ),
      ),
    );
  }

  /// Adds a color-related tool option row with preview, picker, and selector.
  void _addToolOptionColor({
    required List<Widget> widgets,
    required BuildContext context,
    required String name,
    required Key previewKey,
    required Color color,
    required bool isPickFromCanvasActive,
    required ValueChanged<Color> onColorChanged,
    required VoidCallback onPickFromCanvas,
  }) {
    widgets.add(
      ToolAttributeWidget(
        compact: minimal,
        name: name,
        showsName: true,
        childLeft: Column(
          children: <Widget>[
            colorPreviewWithTransparentPaper(
              key: previewKey,
              minimal: minimal,
              color: color,
              onPressed: () {
                showColorPicker(
                  context: context,
                  title: name,
                  color: color,
                  onSelectedColor: onColorChanged,
                );
              },
            ),
            if (!minimal)
              AppButtonIcon(
                icon: AppIcon.eyedropper,
                tooltip: context.l10n.pickColorFromCanvas,
                isSelected: isPickFromCanvasActive,
                onPressed: onPickFromCanvas,
              ),
          ],
        ),
        childRight: minimal
            ? null
            : ColorSelector(
                color: color,
                onColorChanged: onColorChanged,
              ),
      ),
    );
  }

  /// Applies an edited hatch pattern to the brush: the geometry goes to the
  /// shared setting, the cross switch picks between the two hatch styles.
  void _applyBrushHatch(AppProvider appProvider, HatchPattern next) {
    appProvider.hatchPattern = next;
    final BrushStyle style = next.crossed ? BrushStyle.crossHatch : BrushStyle.hatch;
    if (appProvider.brushStyle != style) {
      appProvider.brushStyle = style;
    }
  }

  /// Opens the visual brush library bound to the provider's brush style and
  /// saved brushes.
  void _openBrushLibrary(BuildContext context, AppProvider appProvider) {
    showBrushStylePicker(
      context,
      appProvider.brushStyle,
      (BrushStyle selectedBrushStyle) => appProvider.brushStyle = selectedBrushStyle,
      savedBrushesOf: appProvider,
    );
  }

  /// The Ruler row, shared by the freehand tools, the line and every armed
  /// effect brush.
  Widget _rulerOption(AppProvider appProvider) {
    return RulerToolOption(
      key: Keys.toolRulerTool,
      model: appProvider.rulerModel,
      compact: minimal,
    );
  }

  /// The Symmetry row, shared by every stroke tool and armed effect brush.
  Widget _symmetryOption(AppProvider appProvider) {
    return SymmetryToolOption(
      key: Keys.toolSymmetryTool,
      model: appProvider.symmetryModel,
      compact: minimal,
    );
  }
}

/// Builds a shared picker button used across the tools panel grids.
Widget _buildActionPicker({
  Key? key,
  required bool minimal,
  required String name,
  required AppIcon icon,
  bool isSelected = false,
  required VoidCallback onPressed,
}) {
  return AppButtonIcon.toolOption(
    key: key,
    icon: icon,
    compact: minimal,
    isSelected: isSelected,
    color: null,
    useSourceColors: false,
    onPressed: onPressed,
    tooltip: name,
  );
}
