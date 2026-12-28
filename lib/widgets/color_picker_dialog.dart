import 'package:flutter/services.dart';
import 'package:flutter/widget_previews.dart';
import 'package:flutter/widgets.dart';
import 'package:fpaint/constants/constants.dart';
import 'package:fpaint/helpers/color_helper.dart';
import 'package:fpaint/helpers/log_helper.dart';
import 'package:fpaint/l10n/app_localizations.dart';
import 'package:fpaint/l10n/app_localizations_x.dart';
import 'package:fpaint/models/app_icon_enum.dart';
import 'package:fpaint/providers/layers_provider.dart';
import 'package:fpaint/providers/shell_provider.dart';
import 'package:fpaint/widgets/app_icon.dart';
import 'package:fpaint/widgets/color_preview.dart';
import 'package:fpaint/widgets/color_selector.dart';
import 'package:fpaint/widgets/color_wheel_selector.dart';
import 'package:fpaint/widgets/material_free.dart';
import 'package:fpaint/widgets/top_colors.dart';
import 'package:fpaint/widgets/transparent_background.dart';
import 'package:logging/logging.dart';

final Logger _log = Logger(logNameColorPicker);

enum _ColorPickerMode {
  sliders,
  wheel,
}

/// A bottom sheet that allows the user to pick a color.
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

  /// A callback that is called when the user picks a color.
  final ValueChanged<Color> onColorChanged;

  /// The title of the sheet.
  final String title;

  /// Optional icon shown before the title text.
  final Widget? titleIcon;

  @override
  State<ColorPickerDialog> createState() => _ColorPickerDialogState();
}

class _ColorPickerDialogState extends State<ColorPickerDialog> {
  late Color _currentColor;
  late TextEditingController _hexController;
  _ColorPickerMode _pickerMode = _ColorPickerMode.wheel;
  static const String _plainTextMimeType = 'text/plain';

  /// Below this height, a phone on its side, the wheel and the palettes go
  /// side by side; stacked, only the wheel would be in view.
  static const double _shortSheetHeight = AppLayout.compactHeightBreakpoint * AppLayout.modalSheetMaxHeightFactor;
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
    final LayersProvider layersModel = LayersProvider.of(context);
    final bool isCompact = ShellProvider.maybeOf(context)?.windowSizeClass == WindowSizeClass.compact;

    return PopScope(
      canPop: true,
      onPopInvokedWithResult: (bool didPop, _) {
        if (didPop) {
          widget.onColorChanged(_currentColor);
        }
      },
      child: LayoutBuilder(
        builder: (BuildContext _, BoxConstraints constraints) {
          final Widget content = _buildContent(
            layersModel,
            isShort: isCompact && constraints.maxHeight < _shortSheetHeight,
          );
          final Widget actions = AppButtonRow(actions: _buildActions());

          return AppBottomSheetContent(
            title: widget.title,
            titleIcon: widget.titleIcon,
            // A phone rarely has the height for everything, so the actions stay
            // in view there while the rest scrolls.
            footer: isCompact ? actions : null,
            child: isCompact
                ? content
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[content, actions],
                  ),
          );
        },
      ),
    );
  }

  /// Builds the Cancel / Apply action buttons used by both the dialog and
  /// the small-device layout.
  List<Widget> _buildActions() {
    final AppLocalizations l10n = context.l10n;
    return <Widget>[
      AppRowSecondaryButton(
        onPressed: () => Navigator.of(context).pop(),
        text: l10n.cancel,
      ),
      AppRowPrimaryButton(
        onPressed: () {
          widget.onColorChanged(_currentColor);
          Navigator.of(context).pop();
        },
        text: l10n.apply,
      ),
    ];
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

  /// Builds the content of the dialog, in two columns when it [isShort].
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
    return Padding(
      padding: const EdgeInsets.all(AppSpacing.large),
      child: _buildSections(<Widget>[...picker, ...palettes], spacing: AppSpacing.largest),
    );
  }

  /// The standard colors, the image's own, and the hex value.
  List<Widget> _buildPalettes(LayersProvider layers) {
    final AppLocalizations l10n = context.l10n;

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
      // Hex value edit copy/paste
      Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: <Widget>[
          AppButtonIcon(
            icon: AppIcon.clipboardPaste,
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

  /// Builds one mode label button in the sliders/wheel toggle row.
  Widget _buildPickerModeLabel({
    required Key key,
    required String label,
    required bool selected,
    required VoidCallback onPressed,
  }) {
    return AppButton(
      key: key,
      onPressed: onPressed,
      child: SizedBox(
        width: AppLayout.colorPickerModeLabelMinWidth,
        child: Text(
          label,
          textAlign: TextAlign.center,
          style: AppTextStyle.bodyBold.copyWith(
            color: selected ? AppColors.primary : AppColors.textSecondary,
          ),
        ),
      ),
    );
  }

  /// Builds the control that switches between slider and wheel pickers.
  Widget _buildPickerModeToggle(AppLocalizations l10n) {
    final bool wheelSelected = _pickerMode == _ColorPickerMode.wheel;

    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      spacing: AppSpacing.medium,
      children: <Widget>[
        _buildPickerModeLabel(
          key: Keys.colorPickerModeSlidersButton,
          label: l10n.colorPickerModeSliders,
          selected: !wheelSelected,
          onPressed: () => _setPickerMode(_ColorPickerMode.sliders),
        ),
        AppSwitch(
          key: Keys.colorPickerModeToggle,
          value: wheelSelected,
          onChanged: (bool useWheel) {
            _setPickerMode(
              useWheel ? _ColorPickerMode.wheel : _ColorPickerMode.sliders,
            );
          },
        ),
        _buildPickerModeLabel(
          key: Keys.colorPickerModeWheelButton,
          label: l10n.colorPickerModeWheel,
          selected: wheelSelected,
          onPressed: () => _setPickerMode(_ColorPickerMode.wheel),
        ),
      ],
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

/// Displays a color picker bottom sheet with the given title and initial color.
void showColorPicker({
  required BuildContext context,
  required String title,
  required Color color,
  required ValueChanged<Color> onSelectedColor,
  Widget? titleIcon,
}) {
  // [showAppBottomSheet] re-provides the editor's controller scopes around the
  // sheet subtree, so [ColorPickerDialog] resolves [LayersProvider.of] itself.
  showAppBottomSheet<void>(
    context: context,
    barrierColor: AppColors.transparent,
    builder: (BuildContext _) {
      return ColorPickerDialog(
        title: title,
        titleIcon: titleIcon ?? AppSvgIcon(icon: AppIcon.waterDrop, color: color),
        color: color,
        onColorChanged: (Color color) {
          onSelectedColor(color);
        },
      );
    },
  );
}

/// A preview of [ColorPickerDialog].
@Preview(name: 'ColorPickerDialog')
Widget colorPickerDialogPreview() =>
    ColorPickerDialog(title: 'Title', color: const Color(0xFF2196F3), onColorChanged: (_) {});
