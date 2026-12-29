import 'package:flutter/services.dart';
import 'package:flutter/widget_previews.dart';
import 'package:flutter/widgets.dart';
import 'package:fpaint/constants/constants.dart';
import 'package:fpaint/helpers/color_helper.dart';
import 'package:fpaint/helpers/log_helper.dart';
import 'package:fpaint/l10n/app_localizations.dart';
import 'package:fpaint/l10n/app_localizations_x.dart';
import 'package:fpaint/models/app_icon_enum.dart';
import 'package:fpaint/models/color_palette.dart';
import 'package:fpaint/providers/app_provider.dart';
import 'package:fpaint/providers/inherited_provider.dart';
import 'package:fpaint/widgets/app_icon.dart';
import 'package:fpaint/widgets/color_preview.dart';
import 'package:fpaint/widgets/color_selector.dart';
import 'package:fpaint/widgets/color_wheel_selector.dart';
import 'package:fpaint/widgets/material_free.dart';
import 'package:fpaint/widgets/palette_swatches.dart';
import 'package:fpaint/widgets/top_colors.dart';
import 'package:fpaint/widgets/transparent_background.dart';
import 'package:logging/logging.dart';

final Logger _log = Logger(logNameColorPicker);

enum _ColorPickerMode {
  sliders,
  wheel,
}

/// A dialog that allows the user to pick a color.
///
/// Leaving it keeps the color on show, however it is left, except by Cancel or
/// the Escape key.
class ColorPickerDialog extends StatefulWidget {
  /// Creates a [ColorPickerDialog].
  const ColorPickerDialog({
    super.key,
    required this.title,
    required this.color,
    required this.onColorChanged,
    this.titleIcon,
  });

  /// The initial color to display in the picker.
  final Color color;

  /// Called with the picked color as the dialog closes, unless it is cancelled.
  final ValueChanged<Color> onColorChanged;

  /// The title of the dialog.
  final String title;

  /// Optional icon shown before the title text.
  final Widget? titleIcon;

  @override
  State<ColorPickerDialog> createState() => _ColorPickerDialogState();
}

class _ColorPickerDialogState extends State<ColorPickerDialog> {
  late Color _currentColor;
  late TextEditingController _hexController;
  bool _isCancelled = false;
  _ColorPickerMode _pickerMode = _ColorPickerMode.wheel;
  static const String _plainTextMimeType = 'text/plain';
  @override
  void initState() {
    super.initState();
    _currentColor = widget.color;
    _hexController = TextEditingController(text: colorToHexString(_currentColor));
  }

  @override
  void dispose() {
    _hexController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;

    return PopScope(
      onPopInvokedWithResult: (bool didPop, _) {
        if (didPop && !_isCancelled) {
          widget.onColorChanged(_currentColor);
        }
      },
      child: AppDialog(
        title: widget.title,
        titleIcon: widget.titleIcon,
        onCancel: _cancel,
        content: _buildContent(
          LayersProvider.of(context),
          isShort: AppModalScope.maybeOf(context)?.isShort ?? false,
        ),
        actions: <Widget>[
          AppRowSecondaryButton(
            onPressed: _cancel,
            text: l10n.cancel,
          ),
          AppRowPrimaryButton(
            onPressed: () => Navigator.of(context).pop(),
            text: l10n.apply,
          ),
        ],
      ),
    );
  }

  /// Builds the currently selected picker implementation.
  Widget _buildActivePicker() {
    switch (_pickerMode) {
      case _ColorPickerMode.sliders:
        return ColorSelector(
          color: _currentColor,
          onColorChanged: _setColor,
        );
      case _ColorPickerMode.wheel:
        return ColorWheelSelector(
          color: _currentColor,
          onColorChanged: _setColor,
        );
    }
  }

  /// Builds the content of the dialog. When it [isShort] the wheel and the
  /// palettes go side by side; stacked, only the wheel would be in view.
  Widget _buildContent(LayersProvider layers, {required bool isShort}) {
    final List<Widget> picker = _buildPicker();
    final List<Widget> palettes = _buildPalettes(layers);

    if (isShort) {
      return Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: AppSpacing.large,
        children: <Widget>[
          Expanded(child: _buildSections(picker, spacing: AppSpacing.medium)),
          Expanded(child: _buildSections(palettes, spacing: AppSpacing.large)),
        ],
      );
    }
    return _buildSections(<Widget>[...picker, ...palettes], spacing: AppSpacing.large);
  }

  /// The standard colors, the image's own, the artist's, and the hex value.
  List<Widget> _buildPalettes(LayersProvider layers) {
    final AppLocalizations l10n = context.l10n;
    final ColorPalette? palette = InheritedControllerScope.maybeOf<AppProvider>(
      context,
      listen: false,
    )?.selectedPalette;

    return <Widget>[
      Wrap(
        alignment: WrapAlignment.center,
        spacing: AppSpacing.small,
        runSpacing: AppSpacing.small,
        children: <Widget>[
          for (final Color color in <Color>[
            AppColors.black,
            AppColors.white,
            AppColors.grey,
            AppColors.red,
            AppColors.orange,
            AppColors.yellow,
            AppColors.green,
            AppColors.blue,
            AppColors.purple,
          ])
            ColorPreview(
              color: color,
              border: false,
              minimal: true,
              onPressed: () => _setColor(color),
            ),
        ],
      ),

      //----------------------------
      // Top colors used in the image
      ListenableBuilder(
        listenable: layers.topColorsListenable,
        builder: (BuildContext _, Widget? _) {
          return TopColors(
            colorUsages: layers.topColors,
            onRefresh: layers.evaluateTopColor,
            onColorPicked: (Color color) {
              _setColor(color);
            },
            showHeader: false,
            autoRefreshOnIdle: true,
            refreshRevision: layers.topColorsRefreshRevision,
          );
        },
      ),

      //----------------------------
      // The artist's palette in use
      if (palette != null && palette.colors.isNotEmpty)
        PaletteSwatches(colors: palette.colors, selected: _currentColor, onPicked: _setColor),

      //----------------------------
      // Hex value edit copy/paste
      Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: <Widget>[
          AppButtonIcon(
            icon: AppIcon.clipboardPaste,
            tooltip: l10n.paste,
            onPressed: () async {
              final ClipboardData? data = await Clipboard.getData(_plainTextMimeType);

              if (data?.text == null || data!.text is! String) {
                return;
              }

              try {
                final Color color = getColorFromString(data.text as String);
                _setColor(color);
              } on FormatException catch (e) {
                // Invalid hex color in clipboard; ignore the paste.
                _log.fine('Ignored invalid pasted hex color', e);
              }
            },
          ),
          SizedBox(
            width: AppLayout.inputFieldWidth,
            child: AppTextField(
              controller: _hexController,
              hintText: l10n.hexColor,
              selectAllOnFocus: true,
              onChanged: (String value) {
                try {
                  final Color color = getColorFromString(value);
                  setState(() {
                    _currentColor = color;
                  });
                } on FormatException catch (e) {
                  // Invalid hex color while the user is still typing; ignore.
                  _log.fine('Ignored incomplete hex color input', e);
                }
              },
            ),
          ),
          AppButtonIcon(
            icon: AppIcon.clipboardCopy,
            tooltip: l10n.copyToClipboard,
            onPressed: () {
              Clipboard.setData(
                ClipboardData(
                  text: colorToHexString(_currentColor),
                ),
              );
              context.showSnackBarMessage(
                l10n.hexColorCopiedToClipboard,
              );
            },
          ),
        ],
      ),
    ];
  }

  /// The mode switch, and the chosen picker beside the current color.
  List<Widget> _buildPicker() {
    return <Widget>[
      _buildPickerModeToggle(context.l10n),

      //----------------------------
      // Color preview and selection sliders
      Row(
        spacing: AppSpacing.small,
        children: <Widget>[
          SizedBox(
            height: AppLayout.layerPreviewSize,
            width: AppLayout.layerPreviewSize,
            child: transparentPaperContainer(
              Padding(
                padding: const EdgeInsets.all(AppSpacing.small),
                child: ColorPreview(
                  color: _currentColor,
                  border: false,
                  minimal: false,
                  onPressed: () {},
                ),
              ),
            ),
          ),
          Expanded(
            child: _buildActivePicker(),
          ),
        ],
      ),
    ];
  }

  /// The choice between the sliders and the wheel.
  Widget _buildPickerModeToggle(AppLocalizations l10n) {
    return AppSegmentedControl<_ColorPickerMode>(
      segments: <AppSegment<_ColorPickerMode>>[
        AppSegment<_ColorPickerMode>(
          key: Keys.colorPickerModeSlidersButton,
          value: _ColorPickerMode.sliders,
          label: l10n.colorPickerModeSliders,
        ),
        AppSegment<_ColorPickerMode>(
          key: Keys.colorPickerModeWheelButton,
          value: _ColorPickerMode.wheel,
          label: l10n.colorPickerModeWheel,
        ),
      ],
      selected: _pickerMode,
      onSelected: _setPickerMode,
    );
  }

  Widget _buildSections(List<Widget> sections, {required double spacing}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      spacing: spacing,
      children: sections,
    );
  }

  /// Closes the dialog leaving the color it was opened with.
  void _cancel() {
    _isCancelled = true;
    Navigator.of(context).pop();
  }

  void _setColor(Color color) {
    setState(() {
      _currentColor = color;
      _hexController.text = colorToHexString(color);
    });
  }

  void _setPickerMode(_ColorPickerMode mode) {
    if (_pickerMode == mode) {
      return;
    }

    setState(() {
      _pickerMode = mode;
    });
  }
}

/// Displays a color picker with the given title and initial color.
void showColorPicker({
  required BuildContext context,
  required String title,
  required Color color,
  required ValueChanged<Color> onSelectedColor,
  Widget? titleIcon,
}) {
  // [showAppAdjustment] re-provides the editor's controller scopes around the
  // dialog, so [ColorPickerDialog] resolves [LayersProvider.of] itself.
  showAppAdjustment<void>(
    context: context,
    builder: (BuildContext _) {
      return ColorPickerDialog(
        title: title,
        titleIcon: titleIcon ?? AppSvgIcon(icon: AppIcon.waterDrop, color: color),
        color: color,
        onColorChanged: onSelectedColor,
      );
    },
  );
}

/// A preview of [ColorPickerDialog].
@Preview(name: 'ColorPickerDialog')
Widget colorPickerDialogPreview() =>
    ColorPickerDialog(title: 'Title', color: const Color(0xFF2196F3), onColorChanged: (_) {});
