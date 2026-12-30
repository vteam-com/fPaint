import 'package:flutter/widgets.dart';
import 'package:fpaint/widgets/app_modal_scope.dart';

/// The padded box of a full-width row (a list tile, a menu item), inset as
/// [AppModalScope.rowPadding] says.
class RowContainer extends StatelessWidget {
  /// Creates the [Container].
  const RowContainer({super.key, required this.child, required this.constraints});

  /// Passed to [Container]'s `child`.
  final Widget? child;

  /// Passed to [Container]'s `constraints`.
  final BoxConstraints? constraints;

  @override
  Widget build(BuildContext context) {
    return Container(padding: AppModalScope.rowPadding(context), constraints: constraints, child: child);
  }
}
