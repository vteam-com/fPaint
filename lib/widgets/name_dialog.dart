import 'package:flutter/widget_previews.dart';
import 'package:flutter/widgets.dart';
import 'package:fpaint/constants/constants.dart';
import 'package:fpaint/l10n/app_localizations.dart';
import 'package:fpaint/l10n/app_localizations_x.dart';
import 'package:fpaint/widgets/material_free.dart';

/// Asks what to call something. Resolves to the name typed, trimmed, or to null
/// when the dialog was left or the name is empty.
///
/// [title] says what is being named and [initialName] is what the field holds,
/// selected, so typing replaces it.
Future<String?> showNameDialog({
  required BuildContext context,
  required String title,
  required String initialName,
}) async {
  final String? name = await showAppDialog<String>(
    context: context,
    builder: (BuildContext _) => NameDialog(title: title, initialName: initialName),
  );
  final String trimmed = name?.trim() ?? '';
  return trimmed.isEmpty ? null : trimmed;
}

/// Asks for a name, closing with the one typed. See [showNameDialog].
class NameDialog extends StatefulWidget {
  /// Creates the dialog, its field holding [initialName] selected.
  const NameDialog({super.key, required this.title, required this.initialName});

  /// The name to start from.
  final String initialName;

  /// What is being named.
  final String title;

  @override
  State<NameDialog> createState() => _NameDialogState();
}

class _NameDialogState extends State<NameDialog> {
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
      title: widget.title,
      content: AppTextField(
        key: Keys.nameDialogTextField,
        controller: _controller,
        autofocus: true,
        selectAllOnFocus: true,
        hintText: widget.title,
        onSubmitted: (String _) => _apply(),
      ),
      actions: <Widget>[
        AppRowSecondaryButton(
          onPressed: () => Navigator.pop(context),
          text: l10n.cancel,
        ),
        AppRowPrimaryButton(
          key: Keys.nameDialogApplyButton,
          onPressed: _apply,
          text: l10n.apply,
        ),
      ],
    );
  }

  void _apply() => Navigator.pop(context, _controller.text);
}

/// A preview of [NameDialog].
@Preview(name: 'NameDialog', wrapper: appDialogPreviewScopes)
Widget nameDialogPreview() => const NameDialog(title: 'Layer name', initialName: 'Sky');
