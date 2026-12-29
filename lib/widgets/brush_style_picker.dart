import 'package:flutter/widgets.dart';
import 'package:fpaint/l10n/app_localizations_x.dart';
import 'package:fpaint/models/app_icon_enum.dart';
import 'package:fpaint/models/brush_style.dart';
import 'package:fpaint/models/saved_brush.dart';
import 'package:fpaint/providers/app_provider.dart';
import 'package:fpaint/widgets/app_icon.dart';
import 'package:fpaint/widgets/base_picker.dart';
import 'package:fpaint/widgets/brush_library.dart';
import 'package:fpaint/widgets/brush_style_labels.dart';
import 'package:fpaint/widgets/saved_brush_shelf.dart';

export 'package:fpaint/widgets/brush_library.dart';
export 'package:fpaint/widgets/brush_stroke_preview.dart';
export 'package:fpaint/widgets/brush_style_labels.dart';
export 'package:fpaint/widgets/brush_style_swatch.dart';

/// A visual brush library: the user's saved brushes, then every [BrushStyle],
/// each shown as a live stroke preview. The styles are grouped by
/// [BrushStyleCategory] (the Procreate brush-library pattern).
class BrushStylePicker extends BasePicker<BrushStyle> {
  /// Creates a [BrushStylePicker].
  const BrushStylePicker({
    super.key,
    required super.title,
    required super.value,
    required super.onChanged,
    super.isDialog,
    super.titleIcon,
    this.savedBrushesOf,
  });

  /// The provider whose saved brushes are listed first; null lists none.
  final AppProvider? savedBrushesOf;

  @override
  BasePickerState<BrushStyle> createState() => _BrushStylePickerState();
}

/// The state for [BrushStylePicker].
class _BrushStylePickerState extends BasePickerState<BrushStyle> {
  @override
  BrushStyle clampValue(BrushStyle value) {
    return value; // No clamping needed for enums
  }

  @override
  Widget buildPickerWidget() {
    final AppProvider? appProvider = (widget as BrushStylePicker).savedBrushesOf;
    final Widget library = BrushLibrary(value: currentValue, onChanged: updateValue);
    if (appProvider == null) {
      return library;
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        SavedBrushShelf(
          appProvider: appProvider,
          // Its style is the library's selection from now on.
          onTaken: (SavedBrush brush) => updateValue(brush.style),
        ),
        library,
      ],
    );
  }

  @override
  String formatValue(BrushStyle value) {
    return brushStyleLabel(context.l10n, value);
  }
}

/// Shows the brush library over the canvas.
///
/// The [context] parameter is the [BuildContext] used to show the library.
/// The [brushStyle] parameter is the currently selected brush style.
/// The [onChanged] parameter is called each time a tile is tapped; the library
/// stays open so styles can be compared, like Procreate's brush library.
/// The brushes saved in [savedBrushesOf], if given, are listed first.
void showBrushStylePicker(
  BuildContext context,
  BrushStyle brushStyle,
  void Function(BrushStyle) onChanged, {
  AppProvider? savedBrushesOf,
}) {
  showPicker<BrushStyle>(
    context: context,
    picker: BrushStylePicker(
      isDialog: true,
      title: context.l10n.brushLibrary,
      titleIcon: const AppSvgIcon(icon: AppIcon.lineStyle),
      value: brushStyle,
      onChanged: onChanged,
      savedBrushesOf: savedBrushesOf,
    ),
  );
}
