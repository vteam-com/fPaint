import 'package:desktop_drop/desktop_drop.dart';
import 'package:flutter/widgets.dart';

/// Calls [onFileDropped] with the path of the first file dropped on [child]
/// that has one.
class FileDropTarget extends StatelessWidget {
  /// Creates a drop target around [child].
  const FileDropTarget({
    required this.onFileDropped,
    required this.child,
    super.key,
  });

  /// The widget files are dropped on.
  final Widget child;

  /// Receives the dropped file's path.
  final void Function(String path) onFileDropped;
  @override
  Widget build(BuildContext context) {
    return DropTarget(
      onDragDone: (DropDoneDetails details) {
        for (final DropItem item in details.files) {
          if (item.path.isNotEmpty) {
            onFileDropped(item.path);
            return;
          }
        }
      },
      child: child,
    );
  }
}
