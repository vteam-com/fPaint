import 'package:flutter/widget_previews.dart';
import 'package:flutter/widgets.dart';
import 'package:fpaint/constants/constants.dart';
import 'package:fpaint/l10n/app_localizations.dart';
import 'package:fpaint/l10n/app_localizations_x.dart';
import 'package:fpaint/widgets/material_free.dart';

/// Asks for a layer's name, closing with the one typed.
class RenameLayerDialog extends StatefulWidget {
  /// Creates the dialog, its field holding [initialName] selected.
  const RenameLayerDialog({super.key, required this.initialName});

  /// The name the layer has now.
  final String initialName;

  @override
  State<RenameLayerDialog> createState() => _RenameLayerDialogState();
}

class _RenameLayerDialogState extends State<RenameLayerDialog> {
  late final TextEditingController _controller = TextEditingController(text: widget.initialName);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;

    return AppDialog(
      title: l10n.layerNameTitle,
      content: AppTextField(
        key: Keys.layerRenameTextField,
        controller: _controller,
        autofocus: true,
        selectAllOnFocus: true,
        hintText: l10n.layerNameTitle,
        onSubmitted: (String _) => _apply(),
      ),
      actions: <Widget>[
        AppRowSecondaryButton(
          onPressed: () => Navigator.pop(context),
          text: l10n.cancel,
        ),
        AppRowPrimaryButton(
          key: Keys.layerRenameApplyButton,
          onPressed: _apply,
          text: l10n.apply,
        ),
      ],
    );
  }

  void _apply() => Navigator.pop(context, _controller.text);
}

/// A preview of [RenameLayerDialog].
@Preview(name: 'RenameLayerDialog', wrapper: appDialogPreviewScopes)
Widget renameLayerDialogPreview() => const RenameLayerDialog(initialName: 'Sky');
