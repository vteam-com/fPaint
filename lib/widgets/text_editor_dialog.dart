import 'package:flutter/widgets.dart';
import 'package:fpaint/constants/constants.dart';
import 'package:fpaint/l10n/app_localizations.dart';
import 'package:fpaint/l10n/app_localizations_x.dart';
import 'package:fpaint/models/text_object.dart';
import 'package:fpaint/models/text_tool_state.dart';
import 'package:fpaint/providers/interaction_density.dart';
import 'package:fpaint/widgets/color_chip_button.dart';
import 'package:fpaint/widgets/color_picker_dialog.dart';
import 'package:fpaint/widgets/material_free.dart';
import 'package:fpaint/widgets/text_formatting_controls.dart';

/// Creates or edits text, with shared style controls.
///
/// Leaving it keeps what was typed, however it is left, except by Cancel or
/// the Escape key.
class TextEditorDialog extends StatefulWidget {
  const TextEditorDialog({
    super.key,
    required this.title,
    required this.submitLabel,
    required this.position,
    required this.initialText,
    required this.initialStyle,
    required this.onSubmitted,
    this.onDelete,
  });

  final TextToolState initialStyle;
  final String initialText;
  final VoidCallback? onDelete;
  final ValueChanged<TextObject> onSubmitted;
  final Offset position;
  final String submitLabel;
  final String title;

  @override
  State<TextEditorDialog> createState() => _TextEditorDialogState();
}

class _TextEditorDialogState extends State<TextEditorDialog> {
  late final TextEditingController _controller;

  /// Whether a button already decided what happens to the text.
  bool _isDecided = false;

  /// Whether the text or its style changed since the dialog opened.
  bool _isEdited = false;
  late TextToolState _style;
  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialText);
    _style = widget.initialStyle.copy();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;

    return PopScope(
      onPopInvokedWithResult: (bool didPop, _) {
        if (didPop && !_isDecided && _isEdited && _controller.text.isNotEmpty) {
          _submit();
        }
      },
      child: AppDialog(
        title: widget.title,
        onCancel: _cancel,
        content: _buildContent(l10n),
        actions: <Widget>[
          if (widget.onDelete case final VoidCallback onDelete?)
            AppRowDangerButton(
              text: l10n.delete,
              onPressed: () => _close(onDelete),
            ),
          AppRowSecondaryButton(
            text: l10n.cancel,
            onPressed: _cancel,
          ),
          AppRowPrimaryButton(
            text: widget.submitLabel,
            onPressed: _apply,
          ),
        ],
      ),
    );
  }

  /// Submits the text, or deletes it when it was emptied, and closes.
  void _apply() {
    if (_controller.text.isNotEmpty) {
      _close(_submit);
      return;
    }
    _close(widget.onDelete ?? () {});
  }

  /// The text field over the size, style, alignment and color of the text.
  Widget _buildContent(AppLocalizations l10n) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        AppTextField(
          controller: _controller,
          autofocus: true,
          onChanged: (String _) => _isEdited = true,
          maxLines: null,
          keyboardType: TextInputType.multiline,
          hintText: l10n.enterYourTextHere,
          textAlign: _style.textAlign,
          style: AppTextStyle.input.copyWith(
            fontSize: InteractionDensity.of(context).fontSize,
            color: AppColors.white,
            fontFamily: _style.fontFamily,
            fontWeight: _style.fontWeight,
            fontStyle: _style.fontStyle,
          ),
        ),
        const SizedBox(height: AppSpacing.large),
        AppSlider(
          label: l10n.fontSizeLabel,
          valueLabel: _style.size.round().toString(),
          value: _style.size.clamp(AppLimits.textSizeMin.toDouble(), AppLimits.textSizeMax.toDouble()),
          min: AppLimits.textSizeMin.toDouble(),
          max: AppLimits.textSizeMax.toDouble(),
          // Whole-point steps across the shared text-size range.
          divisions: AppLimits.textSizeMax - AppLimits.textSizeMin,
          onChanged: (double value) => _editStyle(() => _style.size = value),
        ),
        const SizedBox(height: AppSpacing.small),
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: <Widget>[
            TextStyleToggleButtons(
              value: _style,
              onChanged: (TextToolState value) => _editStyle(() => _style = value),
            ),
            const SizedBox(width: AppSpacing.medium),
            TextAlignmentDropdown(
              l10n: l10n,
              value: _style.textAlign,
              onChanged: (TextAlign value) => _editStyle(() => _style.textAlign = value),
            ),
            const Spacer(),
            ColorChipButton(
              key: Keys.textEditorColorButton,
              size: InteractionDensity.of(context).iconButtonSize,
              tooltip: l10n.textColor,
              color: _style.color,
              onPressed: () => showColorPicker(
                context: context,
                title: l10n.textColor,
                color: _style.color,
                onSelectedColor: (Color color) => _editStyle(() => _style.color = color),
              ),
            ),
          ],
        ),
      ],
    );
  }

  void _cancel() => _close(() {});

  /// Closes the dialog with [decision] as the outcome.
  void _close(VoidCallback decision) {
    _isDecided = true;
    decision();
    Navigator.of(context).pop();
  }

  void _editStyle(VoidCallback change) {
    _isEdited = true;
    setState(change);
  }

  void _submit() {
    widget.onSubmitted(
      _style.buildTextObject(
        text: _controller.text,
        position: widget.position,
      ),
    );
  }
}
