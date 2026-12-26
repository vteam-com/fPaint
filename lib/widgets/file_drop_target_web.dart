import 'package:flutter/widgets.dart';

/// The web build's `FileDropTarget`: shows [child] and takes no drops, as a
/// browser drop carries no local file path to open.
class FileDropTarget extends StatelessWidget {
  /// Creates the pass-through around [child]; [onFileDropped] is never called.
  const FileDropTarget({
    required this.onFileDropped,
    required this.child,
    super.key,
  });

  /// The widget shown.
  final Widget child;

  /// Never called on the web.
  final void Function(String path) onFileDropped;
  @override
  Widget build(BuildContext context) => child;
}
