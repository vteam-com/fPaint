import 'package:flutter/widgets.dart';
import 'package:fpaint/constants/constants.dart';
import 'package:fpaint/l10n/app_localizations.dart';
import 'package:fpaint/l10n/app_localizations_x.dart';
import 'package:fpaint/models/app_icon_enum.dart';
import 'package:fpaint/models/text_tool_state.dart';
import 'package:fpaint/providers/app_provider.dart';
import 'package:fpaint/widgets/app_icon.dart';
import 'package:fpaint/widgets/base_picker.dart';
import 'package:fpaint/widgets/brush_size_picker.dart';
import 'package:fpaint/widgets/color_picker_dialog.dart';
import 'package:fpaint/widgets/color_preview.dart';
import 'package:fpaint/widgets/color_selector.dart';
import 'package:fpaint/widgets/picker_slider_tool_option.dart';
import 'package:fpaint/widgets/text_formatting_controls.dart';
import 'package:fpaint/widgets/tool_attribute_widget.dart';

/// Renders font size and color controls for the text tool.
class TextAttributesWidget extends StatelessWidget {
  const TextAttributesWidget({
    super.key,
    required this.minimal,
  });

  final bool minimal;

  @override
  Widget build(BuildContext context) {
    final AppProvider appProvider = AppProvider.of(context);
    final AppLocalizations l10n = context.l10n;

    return Column(
      spacing: AppSpacing.thin,
      children: <Widget>[
        // Font size
        PickerSliderToolOption(
          compact: minimal,
          name: l10n.fontSizeLabel,
          icon: AppIcon.formatSize,
          onOpenPicker: () {
            showBrushSizePicker(
              context: context,
              title: l10n.fontSizeLabel,
              titleIcon: const AppSvgIcon(icon: AppIcon.formatSize),
              value: appProvider.textToolState.size,
              min: AppLimits.textSizeMin.toDouble(),
              max: AppLimits.textSizeMax.toDouble(),
              onChanged: appProvider.setTextToolSize,
            );
          },
          inlineControl: BrushSizePicker(
            title: l10n.fontSizeLabel,
            value: appProvider.textToolState.size,
            min: AppLimits.textSizeMin.toDouble(),
            max: AppLimits.textSizeMax.toDouble(),
            onChanged: appProvider.setTextToolSize,
          ),
        ),

        if (minimal)
          PickerSliderToolOption(
            compact: true,
            name: l10n.textStyle,
            buttonKey: Keys.toolPanelTextStyleButton,
            icon: AppIcon.formatBold,
            onOpenPicker: () => _showTextStylePicker(context, appProvider, l10n),
          )
        else
          ToolAttributeWidget(
            compact: false,
            name: l10n.textStyle,
            childRight: _buildStyleControls(appProvider, l10n),
          ),

        // Font color
        ToolAttributeWidget(
          compact: minimal,
          name: l10n.fontColor,
          showsName: true,
          childLeft: colorPreviewWithTransparentPaper(
            key: Keys.toolPanelFontColor,
            minimal: minimal,
            color: appProvider.textToolState.color,
            onPressed: () {
              showColorPicker(
                context: context,
                title: l10n.fontColor,
                color: appProvider.textToolState.color,
                onSelectedColor: (Color color) {
                  appProvider.setTextToolColor(color);
                },
              );
            },
          ),
          childRight: minimal
              ? null
              : ColorSelector(
                  color: appProvider.textToolState.color,
                  onColorChanged: (Color color) {
                    appProvider.setTextToolColor(color);
                  },
                ),
        ),
      ],
    );
  }

  /// Bold, italic and the alignment, side by side.
  Widget _buildStyleControls(AppProvider appProvider, AppLocalizations l10n) {
    return Row(
      spacing: AppSpacing.medium,
      children: <Widget>[
        TextStyleToggleButtons(
          value: appProvider.textToolState,
          onChanged: appProvider.applyTextToolState,
        ),
        TextAlignmentDropdown(
          l10n: l10n,
          value: appProvider.textToolState.textAlign,
          onChanged: (TextAlign value) {
            final TextToolState nextValue = appProvider.textToolState.copy();
            nextValue.textAlign = value;
            appProvider.applyTextToolState(nextValue);
          },
        ),
      ],
    );
  }

  /// Shows the style controls, which the narrow rail has no room for, in a
  /// dialog.
  void _showTextStylePicker(BuildContext context, AppProvider appProvider, AppLocalizations l10n) {
    showPickerDialog(
      context: context,
      title: l10n.textStyle,
      titleIcon: const AppSvgIcon(icon: AppIcon.formatBold),
      child: ListenableBuilder(
        listenable: appProvider.toolOptionsRepaintListenable,
        builder: (BuildContext _, Widget? _) => _buildStyleControls(appProvider, l10n),
      ),
    );
  }
}
