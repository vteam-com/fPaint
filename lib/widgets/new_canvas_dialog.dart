import 'package:flutter/widgets.dart';
import 'package:fpaint/constants/constants.dart';
import 'package:fpaint/l10n/app_localizations.dart';
import 'package:fpaint/l10n/app_localizations_x.dart';
import 'package:fpaint/widgets/material_free.dart';
import 'package:fpaint/widgets/size_fields_row.dart';

/// The New-canvas dialog: the size fields and a Create button, and a way to
/// start from the copied image instead.
///
/// Sizes are validated by [parsePositiveSize], the same check the canvas-size
/// and image-size sheets use, so a zero, negative or non-numeric size is
/// reported and the dialog stays open. The dialog owns its field controllers
/// and disposes them with its state, after the close animation has finished.
class NewCanvasDialog extends StatefulWidget {
  /// Creates the New-canvas dialog.
  const NewCanvasDialog({
    super.key,
    required this.initialDimension,
    required this.onCreate,
    this.onNewFromClipboard,
  });

  /// Text both size fields start with.
  final String initialDimension;

  /// Called with the validated canvas size when the user taps Create.
  final ValueChanged<Size> onCreate;

  /// Creates the document from the clipboard image instead; when null, the
  /// "New from clipboard" button is not shown.
  final VoidCallback? onNewFromClipboard;

  @override
  State<NewCanvasDialog> createState() => _NewCanvasDialogState();
}

class _NewCanvasDialogState extends State<NewCanvasDialog> {
  late final TextEditingController _heightController = TextEditingController(text: widget.initialDimension);
  bool _lockAspectRatio = false;
  late final TextEditingController _widthController = TextEditingController(text: widget.initialDimension);
  @override
  void dispose() {
    _widthController.dispose();
    _heightController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final VoidCallback? onNewFromClipboard = widget.onNewFromClipboard;

    return AppDialog(
      title: l10n.newCanvasSize,
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.large,
        children: <Widget>[
          SizeFieldsRow(
            widthController: _widthController,
            heightController: _heightController,
            lockAspectRatio: _lockAspectRatio,
            onLockAspectRatioChanged: (bool lock) => setState(() => _lockAspectRatio = lock),
            onSubmitted: _create,
          ),
          if (onNewFromClipboard != null)
            AppButtonText(
              onPressed: () {
                onNewFromClipboard();
                Navigator.of(context).pop();
              },
              text: l10n.newFromClipboard,
            ),
        ],
      ),
      actions: <Widget>[
        AppRowSecondaryButton(
          onPressed: () => Navigator.of(context).pop(),
          text: l10n.cancel,
        ),
        AppRowPrimaryButton(
          onPressed: _create,
          text: l10n.create,
        ),
      ],
    );
  }

  /// Validates the fields and, for a positive size, creates the canvas and
  /// closes the dialog; otherwise reports the problem and stays open.
  void _create() {
    final Size? size = parsePositiveSize(
      context,
      widthText: _widthController.text,
      heightText: _heightController.text,
      mustBePositiveMessage: context.l10n.canvasDimensionsMustBePositive,
    );
    if (size == null) {
      return;
    }
    widget.onCreate(size);
    Navigator.of(context).pop();
  }
}
